# Fire4Nix — receitas experimentais ROCKNIX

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
- glib-networking: módulos GIO GnuTLS e o diretório de módulos retornado por `gio-2.0.pc`.
- libsoup: `libsoup-3.0.so`, `libsoup/soup.h`, `libsoup-3.0.pc`.
- Todos os ELF devem ser AArch64 e não devem depender de bibliotecas do host.

A opção `-Dtls_check=false` em libsoup só evita uma execução de teste durante cross-compilation (o cross-file ROCKNIX exige exe-wrapper). Ela **não desativa TLS**. O módulo GIO TLS de glib-networking é dependência de runtime obrigatória e precisa ser carregado pelo launcher Fire4Nix; validar com HTTPS real antes de considerar o navegador funcional.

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
PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build wpewebkit
PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build fire4nix-launcher
```

The build system recursively resolves `PKG_DEPENDS_TARGET`; the explicit order above is useful for catching the first failing package. Do not run `scripts/install` or a full image build for this validation. After each package, run the sysroot inventory script against the actual `SYSROOT_PREFIX`/shared target sysroot and inspect ELF architecture/linkage.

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
