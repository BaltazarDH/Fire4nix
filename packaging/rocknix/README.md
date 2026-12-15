# Fire4Nix — receitas experimentais ROCKNIX

## Estado mais recente — 2026-12-15 17:56 UTC

A auditoria atual encontrou 1,7 GiB livres no volume de 32 GiB e nenhum container ROCKNIX ativo. A imagem Docker local inicia um shell, mas isoladamente não dispõe das ferramentas de build/cross-compilador configurados. O compilador AArch64 no checkout ROCKNIX existe, porém o sysroot está incompleto (99 itens ausentes) e não há stamps das dependências WPE. Portanto, **não iniciar build** nesta máquina.

O workflow de GitHub Actions também não forneceu runner: sete execuções automáticas terminaram sem jobs/logs, e o dispatch manual do pacote `wpewebkit` retornou HTTP 403 para o token de integração. Nenhum WPE foi compilado e nenhum artefato foi produzido. Os testes estáticos locais passaram, mas não comprovam compilação AArch64. Ver [COLLAB_NOTES.md](../../COLLAB_NOTES.md) para os detalhes da auditoria.

Este diretório contém **rascunhos de receitas package.mk** para integrar o WPE WebKit 2.54.5 ao build system ROCKNIX (RK3326/AArch64).

**Importante:** os arquivos ainda não foram compilados no toolchain ROCKNIX. Não copie para o R36H e não execute `scripts/install` no dispositivo. As receitas são para uma cópia de trabalho do repositório ROCKNIX em um host Linux compatível.

## Destino no checkout ROCKNIX

Copiar cada arquivo para o caminho correspondente:

- `packages/security/libtasn1/package.mk`
- `packages/network/libpsl/package.mk`
- `packages/network/glib-networking/package.mk`
- `packages/web/libsoup/package.mk`
- `packages/web/wpewebkit/package.mk`
- `packages/web/fire4nix-launcher/package.mk`

Os diretórios podem ser criados se ainda não existirem. O resolvedor ROCKNIX indexa a árvore `packages/` e permite construir dependências por `PKG_DEPENDS_TARGET`.

## Dependências já existentes que as receitas reutilizam

- `glib` 2.89.3
- `freetype` 2.14.3 (receita em `packages/print/freetype`; requisito direto do WPE)
- `gnutls` 3.8.13
- `icu` 78.3 (receita em `packages/addons/addon-depends/icu`)
- `nghttp2` 1.70.0
- `sqlite` 3.53.4
- `zlib`
- `libgcrypt` 1.12.2
- `libgpg-error` 1.61

A existência da receita não comprova que headers, bibliotecas e metadados estejam corretos no sysroot. A etapa de build deve conferir cada artefato e interromper em caso de dependência ausente.

## Ordem de compilação esperada

1. `libtasn1`
2. `libpsl` (usa ICU target; validar ICU no sysroot)
3. `glib-networking` (usa GLib + GnuTLS)
4. `libsoup` (usa GLib + nghttp2 + SQLite + libpsl + zlib + glib-networking)
5. `freetype` (dependência obrigatória do WPE WebKit 2.54.5)
6. `wpewebkit` (WPE WebKit 2.54.5, Wayland + GPU process + sandbox)
7. `fire4nix-launcher` (launcher mínimo WPEPlatform)

ROCKNIX constrói dependências automaticamente ao executar `scripts/build <package>`. Não iniciar build de imagem completa.

## Testes de aceitação

Após build de cada pacote, verificar no sysroot:
- libtasn1: `libtasn1.so`, `libtasn1.h`, `libtasn1.pc` se instalado.
- libpsl: `libpsl.so`, `libpsl.h`, `libpsl.pc`.
- glib-networking: `libgiognutls.so` no diretório `giomoduledir` reportado por `gio-2.0.pc`.
- libsoup: `libsoup-3.0.so`, `libsoup/soup.h`, `libsoup-3.0.pc`.
- Todos os ELF devem ser AArch64 e não devem depender de bibliotecas do host.

A opção `-Dtls_check=false` em libsoup só evita uma execução de teste durante cross-compilation (o cross-file ROCKNIX exige exe-wrapper). Ela **não desativa TLS**. O GLib 2.89.3 define `giomoduledir` como `${libdir}/gio/modules`; em ROCKNIX, confira o valor real pelo `gio-2.0.pc` do sysroot. `GIO_EXTRA_MODULES` é reconhecido pelo GIO e varre diretórios adicionais. O wrapper aponta para `/storage/Fire4Nix/lib/gio/modules`, mas o bundle ainda precisa copiar `libgiognutls.so` para lá. HTTPS não foi testado.

## Fontes e integridade

Os SHA-256 das quatro dependências de rede foram conferidos; o tarball WPE 2.54.5 também tem SHA-256 oficial registrado em `docs/WPE-ARM64-RESEARCH.md`. O host de build ainda deve verificar os arquivos efetivamente baixados antes da compilação.

**Estado atual:** receitas experimentais escritas, sem compilação; não instaladas no ROCKNIX nem no R36H.

## WPE WebKit recipe and project overrides

A receita experimental inicial do WPE está em `packages/wpewebkit/package.mk`. Ela fixa WPE WebKit 2.54.5, usa WPEPlatform Wayland, mantém GPU process/GBM/Mali e Bubblewrap sandbox, e desativa inicialmente vídeo/áudio/GStreamer e formatos opcionais que aumentariam muito o grafo. O objetivo é obter primeiro um navegador com HTML/CSS/JavaScript, navegação, entrada e renderização acelerada; mídia será uma etapa separada.

Copiar também os arquivos de `overrides/projects/ROCKNIX/packages/` para o diretório equivalente dentro do checkout ROCKNIX. Eles retiram somente `-sysroot` de quatro receitas addon/runtime que precisam exportar SDK para o WebKit: ICU, HarfBuzz ICU, libseccomp e wayland-protocols. Sem isso, o CMake não encontra headers/bibliotecas/metadados no sysroot apesar de os pacotes existirem.

O sandbox permanece ligado. O CMake grava os caminhos absolutos `/storage/Fire4Nix/bin/bwrap` e `/storage/Fire4Nix/bin/xdg-dbus-proxy`; o deploy deverá copiar esses executáveis e suas bibliotecas runtime para o bundle. O build cross não executa esses binários, mas o runtime precisa validar namespaces, seccomp, D-Bus proxy e permissões no R36H.

**A receita WPE e os overrides são rascunhos não testados.** Não copiar para o aparelho. Antes de build real, conferir os nomes de dependências no checkout, validar os quatro overrides e executar build por pacote no host ROCKNIX.

## Build order (host only)

After copying recipes and overrides into a clean ROCKNIX checkout, build packages individually. Example from the ROCKNIX repository root:

```sh
PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build libtasn1
PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build libpsl
PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build glib-networking
PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build libsoup
PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build freetype
PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build wpewebkit
PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build fire4nix-launcher
```

O sistema de build resolve `PKG_DEPENDS_TARGET` recursivamente; as receitas existentes (GLib, GnuTLS, ICU, HarfBuzz ICU, FreeType e stack gráfico) serão reutilizadas, sem receitas Fire4Nix duplicadas. A ordem explícita ajuda a localizar a primeira falha. Não execute `scripts/install` nem build de imagem. Após cada pacote, valide os artefatos e ELF AArch64; caminhos do sysroot não substituem a inspeção final de dependências/ABI.

## Pré-condições e gates incrementais

**Não iniciar os comandos acima com o espaço atual.** Na inspeção de 2026-12-15 havia apenas 1,1 GiB livres em `/workspaces` (volume de 32 GiB, 97% utilizado). O workflow Fire4Nix exige pelo menos 35 GiB livres antes de iniciar um cross-build direcionado; esse valor é uma barreira operacional, não uma medição que garanta espaço suficiente. A recomendação ROCKNIX de 200 GB se refere a build integral de dispositivo. Não remova fontes, stamps ou arquivos para liberar espaço.

O stamp agregado da toolchain e o compilador GCC AArch64 existem, mas não há stamps target das dependências WPE listadas abaixo. O sysroot atual é `/workspaces/rocknix-distribution/build.ROCKNIX-RK3326.aarch64/toolchain/aarch64-rocknix-linux-gnu/sysroot`; contém somente a base da toolchain, não o grafo WPE.

Todos os comandos são **para execução manual posterior**, no container já aberto, a partir de `/workspaces/rocknix-distribution`. Pare após qualquer gate falhar:

1. **libtasn1** — depende da toolchain/Autotools host já construída.

   ```sh
   PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build libtasn1
   ```

   Gate: `usr/include/libtasn1.h`, `usr/lib/libtasn1.so*` e `usr/lib/pkgconfig/libtasn1.pc`; confira o ELF AArch64.
2. **libpsl** — requer ICU; a receita existente é ICU 78.3, com override Fire4Nix para exportar SDK ao sysroot.

   ```sh
   PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build libpsl
   ```

   Gate: `usr/include/libpsl.h`, `usr/lib/libpsl.so*` e `usr/lib/pkgconfig/libpsl.pc`; confira o ELF AArch64.
3. **glib-networking** — usa GLib/GIO 2.89.3 e GnuTLS 3.8.13 existentes; ambos ainda precisam ser construídos para o target neste checkout.

   ```sh
   PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build glib-networking
   ```

   Gate: `gio-2.0.pc` resolve `giomoduledir`, e `libgiognutls.so` aparece nesse diretório do sysroot; confira o ELF AArch64. O Meson registra `gio-querymodules` como post-install.
4. **libsoup** — usa GLib, nghttp2, SQLite, libpsl, zlib e glib-networking.

   ```sh
   PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build libsoup
   ```

   Gate: `usr/include/libsoup-3.0/libsoup/soup.h`, `usr/lib/libsoup-3.0.so*` e `usr/lib/pkgconfig/libsoup-3.0.pc`; confira o ELF AArch64.
5. **freetype** — a receita ROCKNIX 2.14.3 satisfaz o mínimo WPE 2.9.0, mas não há stamp target nem `freetype2.pc` no sysroot atual. HarfBuzz também depende dela.

   ```sh
   PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build freetype
   ```

   Gate: `usr/include/freetype2/ft2build.h`, `usr/lib/libfreetype.so*` e `usr/lib/pkgconfig/freetype2.pc`; confira o ELF AArch64.
6. **wpewebkit** — além das receitas acima, requer HarfBuzz ICU, ICU, JPEG/PNG/WebP, libepoxy, xkbcommon, libxml2, libgcrypt, libdrm, GBM/Mesa, libmali, Wayland/protocols, ATK, XSLT, LCMS, libseccomp, Bubblewrap, xdg-dbus-proxy e ferramentas host CMake/Ninja/Python/Bison/Flex. A resolução recursiva constrói dependências sem stamps.

   ```sh
   PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build wpewebkit
   ```

   Gate: `wpe-webkit-2.0.pc`, `wpe-platform-2.0.pc`, bibliotecas WPE e processos AArch64 `storage/Fire4Nix/libexec/{WPEWebProcess,WPENetworkProcess,WPEGPUProcess}` no sysroot/package stage. A receita configura `LIBEXEC_INSTALL_DIR=/storage/Fire4Nix/libexec`; esse é também o valor compilado em `PKGLIBEXECDIR`.
7. **fire4nix-launcher** — só depois de `wpe-webkit-2.0.pc`, `wpe-platform-2.0.pc` e `gio-unix-2.0.pc` estarem visíveis pelo pkg-config target.

   ```sh
   PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build fire4nix-launcher
   ```

   Gate: `build.ROCKNIX-RK3326.aarch64/install_pkg/fire4nix-launcher-0.1.0/storage/Fire4Nix/bin/fire4nix-launcher` é AArch64 e o wrapper fica em `usr/bin/fire4nix-browser`. Por `PKG_BUILD_FLAGS=-sysroot`, esse pacote instala no `install_pkg`, não exporta o próprio executável ao sysroot.

Para validar arquitetura, use `file -L <caminho-do-ELF>` e confirme `ARM aarch64`; para o pkg-config target, use o `pkg-config` do toolchain com `PKG_CONFIG_LIBDIR` restrito ao sysroot. O launcher usa `wpe_web_view_get_wpe_view()` e símbolos WPEPlatform; seus módulos são `wpe-webkit-2.0`, `wpe-platform-2.0` e `gio-unix-2.0`.

Os executáveis auxiliares Bubblewrap e xdg-dbus-proxy vêm de receitas ROCKNIX existentes com `-sysroot`: os pacotes os instalam em seus próprios `install_pkg/.../usr/bin`. A compilação cruzada só verifica que `BWRAP_EXECUTABLE` e `DBUS_PROXY_EXECUTABLE` são caminhos absolutos; ainda não existe etapa que os copie para os caminhos compilados `/storage/Fire4Nix/bin/{bwrap,xdg-dbus-proxy}`. O mesmo trabalho de estágio é necessário para levar `libgiognutls.so` de `giomoduledir` a `/storage/Fire4Nix/lib/gio/modules`. Isso não impede a configuração cross, mas bloqueia um runtime completo.

The WPE recipe's first profile deliberately has no audio/video. Media support needs a separate GStreamer override because the stock ROCKNIX gst-plugins-base recipe disables several components that WebKit's CMake checks expect.

## Aplicar o overlay automaticamente

No host Linux, depois de clonar/atualizar Fire4Nix e ROCKNIX:

```sh
sh /caminho/Fire4nix/packaging/rocknix/apply-overlay.sh /caminho/ROCKNIX
```

O script copia seis receitas, quatro overrides e os três arquivos fonte do launcher. Se qualquer destino já existir, ele interrompe sem sobrescrever; compare e integre manualmente nesse caso. Ele não executa build nem instalação.

## Launcher mínimo

O overlay inclui também `packages/web/fire4nix-launcher/package.mk` e copia `launcher/fire4nix-launcher.c`, `launcher/Makefile` e `launcher/fire4nix-browser.sh` para o diretório do pacote. Depois de compilar WPE, construir:

```sh
PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build fire4nix-launcher
```

Este primeiro launcher serve apenas para validar WPEPlatform/Wayland e carregar uma URL; não é ainda a interface completa do navegador.

O pacote instala o executável do launcher em `/storage/Fire4Nix/bin/fire4nix-launcher` e o wrapper de entrada em `/usr/bin/fire4nix-browser`. O deploy final deverá colocar:
- subprocessos `WPEWebProcess`, `WPENetworkProcess`, `WPEGPUProcess` em `/storage/Fire4Nix/libexec/`;
- módulo TLS GIO em `/storage/Fire4Nix/lib/gio/modules/`;
- bibliotecas não fornecidas pelo firmware em `/storage/Fire4Nix/lib/`;
- Bubblewrap e `xdg-dbus-proxy` nos caminhos absolutos configurados pelo WPE.

Não copiar bibliotecas Mali/EGL/GLES/GBM/Wayland/DRM genéricas para o bundle. O wrapper define `GIO_EXTRA_MODULES`, `LD_LIBRARY_PATH` e diretórios XDG persistentes. `WEBKIT_EXEC_PATH` não escolhe os subprocessos no perfil de produção `DEVELOPER_MODE=OFF`; esse caminho é compilado via `LIBEXEC_INSTALL_DIR=/storage/Fire4Nix/libexec`. O wrapper sozinho não empacota nem seleciona um backend TLS. A montagem do bundle e a validação de HTTPS continuam pendentes.

### Estado observado do toolchain

Em 2026-12-15, o container `ecstatic_ptolemy` permanece ativo e não há compilação de pacotes em execução. O stamp agregado `toolchain/build_target` e o compilador GCC 16.2.0 AArch64 estão presentes. O sysroot contém glibc, mas ainda não contém metadados de GLib/FreeType nem headers EGL/GBM/libdrm; portanto, não está pronto para compilar WPE. OpenSSL 3.6.3 está instalado apenas como ferramenta host. Esta inspeção e os testes locais não são validação de execução no R36H.

Para continuar manualmente no container existente (não executado nesta revisão):

```sh
cd /workspaces/rocknix-distribution
PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build fire4nix-launcher
```

O build direcionado resolve as dependências do launcher e deve reutilizar stamps válidos. Não usar `make clean`, não iniciar build de imagem e não instalar no dispositivo até validar o bundle e a lista de dependências ELF.

### Integridade dos pacotes

Os checksums dos tarballs libtasn1 4.21.0 e libpsl 0.23.3 foram conferidos contra fontes de release independentes. libpsl declara MIT e BSD-3-Clause. O host deve ainda verificar os arquivos baixados no momento do build; checksum registrado não substitui verificação local.

## GitHub Actions — compilação cruzada direcionada

O workflow `.github/workflows/rocknix-wpe-build.yml` foi adicionado à branch `feature/ssh-deploy-rocknix`.

- Em push que altera `packaging/rocknix/**`, o workflow clona a branch `next` do ROCKNIX, registra o commit exato, aplica o overlay e verifica os scripts.
- Usa a imagem de build oficial `ghcr.io/rocknix/rocknix-build:latest`; não constrói a imagem completa do ROCKNIX.
- O alvo padrão é `fire4nix-launcher`, cuja árvore de dependências inclui WPE WebKit e as receitas experimentais.
- A compilação só começa se o runner tiver pelo menos 35 GiB livres após limpeza de ferramentas pré-instaladas. Esse limite é uma proteção operacional, não uma garantia de que o build caberá.
- O tempo máximo do job é de seis horas. O resultado de instalação dos pacotes, a revisão ROCKNIX usada e o log são publicados como artefato por sete dias.
- Também é possível iniciar manualmente o workflow na aba **Actions** e escolher um pacote individual.

O primeiro run deve ser tratado como experimento. Runner padrão pode não ter armazenamento, RAM ou tempo suficientes para compilar todo o grafo WPE. Falhas por limite do runner não demonstram incompatibilidade do código com RK3326. Nenhum artefato deve ser instalado no R36H antes da auditoria ELF, dependências, sandbox e TLS.

A documentação ROCKNIX recomenda 200 GB livres para uma compilação completa de dispositivo; este workflow tenta somente um pacote e suas dependências, não uma imagem de sistema. A disponibilidade de espaço do runner é medida antes de iniciar o build.

### Resultado da primeira tentativa do workflow

A execução inicial do GitHub Actions (run `49483733067`) terminou em falha e a API retornou zero jobs. Assim, não há evidência de que um runner tenha iniciado; clone, overlay, pull do container e build não foram executados. Os endpoints consultados não expuseram a causa detalhada. Tratar como falha anterior ao job, não como erro do WPE ou incompatibilidade RK3326. Não foi gerado artefato e não houve compilação. Investigar validação/acionamento do workflow antes de repetir a execução.
