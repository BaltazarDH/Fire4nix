# Fire4Nix — receitas experimentais ROCKNIX

## Estado auditado — 2026-12-15 18:10 UTC

A auditoria encontrou 1,7 GiB livres no volume de 32 GiB e nenhum container ROCKNIX ativo. A imagem Docker local inicia um shell, mas precisa do checkout montado e das ferramentas/ambiente ROCKNIX para construir. O compilador AArch64 GCC 16.2.0 existe, porém o sysroot está incompleto (99 itens ausentes) e os únicos stamps target observados são `toolchain`, `glibc` e `libxcrypt`. O `install_pkg` contém só `glibc-2.44` e `libxcrypt-4.5.2`, sem WPE/launcher. Portanto, **não iniciar build** nesta máquina.

As 13 alterações não rastreadas no checkout ROCKNIX foram comparadas com o overlay Fire4Nix e são idênticas. O checkout local está em `197692608a91c4c474266384ce7f198554867858`; `origin/next` está em `0ecdf311d929cd4ec16941c97835e1a8ecf38583`, dois commits à frente apenas por alteração no recipe `mame-lr`. Os runs após as atualizações (`49618661222` e `49619068740`) terminaram sem jobs/logs; dispatch manual anterior retornou HTTP 403. Nenhum WPE foi compilado e nenhum artefato foi publicado. Ver [STATUS_COMPLETO.md](../../docs/STATUS_COMPLETO.md), [BUILD_REPRODUCIBLE.md](../../docs/BUILD_REPRODUCIBLE.md) e [RELATORIO_SYNCHRONIZACAO.md](../../docs/RELATORIO_SYNCHRONIZACAO.md).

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

**Estado atual:** receitas experimentais escritas. O launcher ainda depende de um build AArch64 bem-sucedido e de validação física no R36H; não declare o navegador pronto até passar por esses gates.

## WPE WebKit recipe and project overrides

A receita experimental inicial do WPE está em `packages/wpewebkit/package.mk`. Ela fixa WPE WebKit 2.54.5, usa WPEPlatform Wayland, mantém GPU process/GBM/Mali e Bubblewrap sandbox, e desativa inicialmente vídeo/áudio/GStreamer e formatos opcionais que aumentariam muito o grafo. O objetivo é obter primeiro um navegador com HTML/CSS/JavaScript, navegação, entrada e renderização acelerada; mídia será uma etapa separada.

Copiar também os arquivos de `overrides/projects/ROCKNIX/packages/` para o diretório equivalente dentro do checkout ROCKNIX. Os três overrides restantes retiram somente `-sysroot` de receitas addon/runtime que precisam exportar SDK para o WebKit: HarfBuzz ICU, libseccomp e wayland-protocols. **Não criar override separado para ICU**: o ROCKNIX pinado já fornece `projects/ROCKNIX/packages/textproc/icu/package.mk`, que faz `unset PKG_BUILD_FLAGS` e exporta os arquivos de desenvolvimento ao sysroot. Uma segunda receita em `devel/icu` duplica o nome do pacote e interrompe o resolvedor.

O sandbox permanece ligado. O CMake grava os caminhos absolutos `/storage/Fire4Nix/bin/bwrap` e `/storage/Fire4Nix/bin/xdg-dbus-proxy`; o deploy deverá copiar esses executáveis e suas bibliotecas runtime para o bundle. O build cross não executa esses binários, mas o runtime precisa validar namespaces, seccomp, D-Bus proxy e permissões no R36H.

**A receita WPE e os overrides são rascunhos não testados.** Não copiar para o aparelho. Antes de build real, conferir os nomes de dependências no checkout, validar os três overrides e executar build por pacote no host ROCKNIX.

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

Todos os comandos são **para execução manual posterior** em um Linux/Docker preparado conforme [BUILD_REPRODUCIBLE.md](../../docs/BUILD_REPRODUCIBLE.md). Pare após qualquer gate falhar:

1. **libtasn1** — depende da toolchain/Autotools host já construída.

   ```sh
   PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build libtasn1
   ```

   Gate: `usr/include/libtasn1.h`, `usr/lib/libtasn1.so*` e `usr/lib/pkgconfig/libtasn1.pc`; confira o ELF AArch64.
2. **libpsl** — requer ICU; a receita existente é ICU 78.3, cuja receita de projeto já exporta os arquivos de desenvolvimento ao sysroot; não adicionar uma segunda receita ICU.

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

O script copia seis receitas, três overrides e os três arquivos fonte do launcher (12 arquivos no total). Se qualquer destino já existir, ele interrompe sem sobrescrever; compare e integre manualmente nesse caso. Ele não executa build nem instalação.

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

Não copiar bibliotecas Mali/EGL/GLES/GBM/Wayland/DRM genéricas para o bundle. O wrapper define `GIO_EXTRA_MODULES`, `LD_LIBRARY_PATH` e diretórios XDG persistentes. Os subprocessos WPE são instalados no `LIBEXEC_INSTALL_DIR` absoluto compilado no engine; `WEBKIT_EXEC_PATH` não redireciona subprocessos no perfil `DEVELOPER_MODE=OFF`. As bibliotecas gráficas vêm do firmware. O build não comprova que Bubblewrap funciona com os namespaces/permissões do kernel, que o Wayland aceita a janela, nem que HTTPS/renderização funcionam no dispositivo.

### Empacotar e instalar no R36H

Quando o workflow `fire4nix-launcher` terminar com sucesso, o artifact deverá incluir:

- `fire4nix-runtime.tar.gz`: bundle relocável sob `/storage/Fire4Nix`, com launcher, subprocessos WPE, bibliotecas target, módulo TLS GIO, Bubblewrap, proxy D-Bus e `ui/home.html`;
- `fire4nix-install-runtime.sh`: instalador para o R36H;
- `install_pkg.tar.gz`, logs e metadata de build para auditoria.

Copie os dois primeiros arquivos para o armazenamento do R36H por SSH ou cartão SD. No console, dentro da sessão Sway/Wayland, execute:

```sh
sh /storage/Download/fire4nix-install-runtime.sh /storage/Download/fire4nix-runtime.tar.gz
sh /storage/Fire4Nix/bin/fire4nix-browser
```

O instalador exige AArch64 e `/storage` gravável, valida os arquivos antes da troca, preserva `config`, `data` e `cache` e restaura a instalação anterior se a instalação falhar. Ele não modifica `/usr`, não instala pacotes do sistema e não inicia o navegador automaticamente. O launcher abre `ui/home.html`; os controles de navegação dependem do `gptokeyb` do ROCKNIX. Para remover manualmente, pare o navegador e remova somente `/storage/Fire4Nix`.

O bundle inclui bibliotecas de espaço de usuário encontradas nos stages do build, mas exclui deliberadamente EGL/GLES, Mali, GBM, DRM, Wayland e Vulkan para usar as bibliotecas do firmware. Faça primeiro um teste curto; mantenha acesso SSH e o backup da instalação até validar abertura, navegação HTTPS, controle, consumo de RAM e encerramento. O runtime WPE é um launcher mínimo em tela cheia, ainda sem abas ou barra de ferramentas integrada.

### Estado observado do toolchain

O snapshot da manhã de 2026-12-15 registrou GCC 16.2.0 e o stamp agregado da toolchain, mas o container aberto naquela hora não está disponível na auditoria mais recente. O sysroot não tem metadata de GLib/FreeType nem headers EGL/GBM/libdrm necessários ao WPE. Consulte o estado atual no início deste README e em [STATUS_COMPLETO.md](../../docs/STATUS_COMPLETO.md).

Para build manual em um Linux/Docker com espaço suficiente, use os pins e o comando reproduzível em [BUILD_REPRODUCIBLE.md](../../docs/BUILD_REPRODUCIBLE.md); não presuma que o container ainda existe. Não usar `make clean`, não iniciar build de imagem e não instalar no dispositivo.

### Integridade dos pacotes

Os checksums dos tarballs libtasn1 4.21.0 e libpsl 0.23.3 foram conferidos contra fontes de release independentes. libpsl declara MIT e BSD-3-Clause. O host deve ainda verificar os arquivos baixados no momento do build; checksum registrado não substitui verificação local.

## GitHub Actions — compilação cruzada direcionada

O workflow `.github/workflows/rocknix-wpe-build.yml` executa apenas `scripts/build <package>` para RK3326/AArch64, não a imagem completa. Usa o ROCKNIX auditado `197692608a91c4c474266384ce7f198554867858` e a imagem builder pinada por digest. `workflow_dispatch` permite escolher um dos seis alvos Fire4Nix e um ref ROCKNIX; pushes de recipes/scripts do overlay usam `fire4nix-launcher`.

O runner deve ter 35 GiB livres depois de checkout e pull do builder. O workflow executa testes estáticos, aplica o overlay sem sobrescrita, passa ao container somente PROJECT/DEVICE/ARCH/BUILD_DIR/BUILD_PACKAGE, registra os commits e versão do cross-compiler, valida ELF AArch64 do stage escolhido e exige WPE libraries/processes nos alvos WPE/launcher. Logs e metadata são preservados; o tarball de stages só é produzido após a validação.

O `install_pkg` da máquina auditada contém apenas `glibc-2.44` e `libxcrypt-4.5.2`; não há artefato WPE publicado. As execuções automáticas anteriores (incluindo run `49609927031`) encerraram sem jobs/logs, e o dispatch manual retornou HTTP 403 para o token disponível. A causa de não agendamento continua desconhecida. Não tratar a falha de agendamento como erro de build ou como evidência de incompatibilidade WPE. Veja [RELATORIO_SYNCHRONIZACAO.md](../../docs/RELATORIO_SYNCHRONIZACAO.md) para o estado do run da sincronização.


## Diagnóstico CI — run #15 (2026-12-16)

O run [49621388281](https://github.com/BaltazarDH/Fire4nix/actions/runs/49621388281) passou pelo checkout SHA-256, testes estáticos, aplicação do overlay, pull da imagem e gate de espaço. A compilação parou durante a resolução das dependências com: `Error - multiple package folders for package icu`. O overlay havia criado `projects/ROCKNIX/packages/devel/icu`, enquanto o ROCKNIX pinado já contém `projects/ROCKNIX/packages/textproc/icu`. O erro foi corrigido removendo o override ICU e as duas operações correspondentes do `apply-overlay.sh`; o README de overrides agora documenta por que ICU deve permanecer no caminho stock. O artefato #15 contém apenas metadata e log (não há pacote validado). O próximo run deve confirmar que a resolução do ICU passa; não declarar sucesso do navegador até validar os ELF AArch64 e os processos/bibliotecas WPE.
