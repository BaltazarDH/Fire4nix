# Dependências e overlay ROCKNIX

## Origem do código ROCKNIX

- URL: `https://github.com/ROCKNIX/distribution.git`
- Branch local: `next`
- Commit local usado nas inspeções do build: `197692608a91c4c474266384ce7f198554867858`
- Commit de `origin/next` consultado em 2026-12-15: `0ecdf311d929cd4ec16941c97835e1a8ecf38583`
- A branch local estava dois commits atrás. A comparação dos commits mostrou somente uma alteração upstream em `projects/ROCKNIX/packages/emulators/libretro/mame-lr/package.mk`; não havia alterações rastreadas locais no ROCKNIX.

O workflow fixa por padrão o commit local auditado, mas aceita um branch/tag/commit alternativo por input. O overlay é deliberadamente aplicado em um checkout limpo; `apply-overlay.sh` falha em vez de sobrescrever destinos existentes.

## Alterações locais encontradas no ROCKNIX

O checkout ROCKNIX tinha 13 arquivos não rastreados. Todos foram comparados byte a byte com suas fontes rastreadas no Fire4Nix e deram `MATCH`; não foi necessário recuperar conteúdo exclusivo do ROCKNIX. Foram preservados no checkout e suas cópias versionadas ficam nos caminhos Fire4Nix abaixo.

| Conteúdo | Fire4Nix (origem versionada) | Destino ROCKNIX |
|---|---|---|
| libtasn1 | `packaging/rocknix/packages/libtasn1/package.mk` | `packages/security/libtasn1/package.mk` |
| libpsl | `packaging/rocknix/packages/libpsl/package.mk` | `packages/network/libpsl/package.mk` |
| glib-networking | `packaging/rocknix/packages/glib-networking/package.mk` | `packages/network/glib-networking/package.mk` |
| libsoup | `packaging/rocknix/packages/libsoup/package.mk` | `packages/web/libsoup/package.mk` |
| WPE WebKit | `packaging/rocknix/packages/wpewebkit/package.mk` | `packages/web/wpewebkit/package.mk` |
| launcher package | `packaging/rocknix/packages/fire4nix-launcher/package.mk` | `packages/web/fire4nix-launcher/package.mk` |
| Launcher C | `packaging/rocknix/launcher/fire4nix-launcher.c` | `packages/web/fire4nix-launcher/launcher/fire4nix-launcher.c` |
| Launcher Makefile | `packaging/rocknix/launcher/Makefile` | `packages/web/fire4nix-launcher/launcher/Makefile` |
| Browser wrapper | `packaging/rocknix/launcher/fire4nix-browser.sh` | `packages/web/fire4nix-launcher/launcher/fire4nix-browser.sh` |
| ICU override | `packaging/rocknix/overrides/projects/ROCKNIX/packages/devel/icu/package.mk` | `projects/ROCKNIX/packages/devel/icu/package.mk` |
| HarfBuzz ICU override | `packaging/rocknix/overrides/projects/ROCKNIX/packages/graphics/harfbuzz-icu/package.mk` | `projects/ROCKNIX/packages/graphics/harfbuzz-icu/package.mk` |
| libseccomp override | `packaging/rocknix/overrides/projects/ROCKNIX/packages/security/libseccomp/package.mk` | `projects/ROCKNIX/packages/security/libseccomp/package.mk` |
| wayland-protocols override | `packaging/rocknix/overrides/projects/ROCKNIX/packages/wayland/wayland-protocols/package.mk` | `projects/ROCKNIX/packages/wayland/wayland-protocols/package.mk` |

Nenhuma das 13 alterações foi commitada no ROCKNIX upstream. Elas são contribuição específica Fire4Nix, versionada no repositório Fire4Nix; não há patch adicional pendente para extrair do checkout ROCKNIX.

## Receitas Fire4Nix e integridade de fontes

Os SHA-256 abaixo são os valores fixados em `package.mk`. O build ROCKNIX verifica os downloads contra esses valores; a existência do hash no recipe não prova que o tarball foi baixado ou compilado nesta máquina.

| Pacote | Versão | SHA-256 | Papel |
|---|---:|---|---|
| libtasn1 | 4.21.0 | `1d8a444a223cc5464240777346e125de51d8e6abf0b8bac742ac84609167dc87` | ASN.1 requerido pela pilha de rede |
| libpsl | 0.23.3 | `93941f85a1e7bd593fa94f299233cb5dfc91cd144fd9a78a6ceb75001c5b03be` | Public Suffix List; usa ICU |
| glib-networking | 2.90.1 | `ea95636590098355a05e3027579dba1a9a950b05e456b2488ea03d82e4b6c18a` | Módulos GIO, TLS GnuTLS habilitado |
| libsoup | 3.8.2 | `9e15633566bf262f052a7cd5b873538df83477b966ac5c7ca9705b2d0bad9570` | HTTP(S), TLS provido por glib-networking |
| WPE WebKit | 2.54.5 | `f9b8bad19d2873a5a433b2d69877319ad1d910cb10fce7d35e2ae8ac42f6f77c` | Engine WPEPlatform Wayland |
| fire4nix-launcher | 0.1.0 | local; sem tarball upstream | Launcher C + wrapper |

O workflow constrói o container ROCKNIX pelo digest `ghcr.io/rocknix/rocknix-build@sha256:c51ef6d26d4620534043ccccec76a8008bededcbb20998dfba239ed1b0dfce01`. A imagem observada era Linux/amd64. As actions usadas pelo workflow também estão fixadas em SHAs imutáveis.

## Dependências ROCKNIX reutilizadas

Versões lidas das receitas no checkout local `1976926`. Receita existente não significa artefato de target presente no sysroot.

| Grupo | Pacotes e versões | Caminhos representativos |
|---|---|---|
| Base/runtime | GLib 2.89.3; FreeType 2.14.3; GnuTLS 3.8.13; ICU 78.3; nghttp2 1.70.0; SQLite 3.53.4; zlib 1.3.2; libgcrypt 1.12.2; libgpg-error 1.61 | `packages/devel/glib`, `packages/print/freetype`, `packages/security/gnutls`, `packages/addons/addon-depends/icu` |
| Web/codec | libjpeg-turbo 3.2.0; libepoxy 1.5.10; libxkbcommon 1.13.2; libxml2 2.15.3; libpng 1.6.58; libwebp 1.6.0 | `packages/graphics`, `packages/wayland`, `packages/textproc`, `projects/ROCKNIX/packages/graphics/libwebp` |
| Graphics/Wayland | libdrm 2.4.134; Mesa 26.2.0; libmali recipe revision `0fe30426b822699f0a660268a6040fdafce229d1`; Wayland 1.26.0; wayland-protocols 1.49 | `packages/graphics`, `packages/wayland`, `projects/ROCKNIX/packages/graphics/libmali` |
| Accessibility/sandbox | ATK 2.38.0; at-spi2-atk 2.38.0; libxslt 1.1.45; LCMS2 2.19.1; libseccomp 2.6.1; Bubblewrap 0.11.2; xdg-dbus-proxy 0.1.7 | `packages/addons/addon-depends`, `projects/ROCKNIX/packages/tools`, `packages/security` |
| Host tools | CMake 4.4.2; Ninja 1.13.2; Python 3.14.7; Bison 3.8.2; Flex 2.6.4 | `packages/devel`, `packages/python`, `packages/lang` |

`PKG_DEPENDS_TARGET` no recipe `wpewebkit` inclui `toolchain`, os host tools acima, GLib, FreeType, HarfBuzz ICU, ICU, JPEG, epoxy, libsoup, xkbcommon, libxml2, PNG, SQLite, WebP, zlib, libgcrypt, libtasn1, libdrm, Mesa, libmali, Wayland/protocols, ATK/at-spi2-atk, XSLT, LCMS2, libseccomp, Bubblewrap e xdg-dbus-proxy. A comparação estática confirmou que todos os identificadores diretos resolvem para `PKG_NAME` existentes no ROCKNIX examinado.

## Overrides de projeto

Os quatro overrides em `packaging/rocknix/overrides/projects/ROCKNIX/packages/` incluem a receita global original e removem somente `-sysroot` de `PKG_BUILD_FLAGS`:

- ICU e HarfBuzz ICU passam a exportar headers, bibliotecas e `.pc` para o sysroot de compilação WPE.
- libseccomp exporta o SDK necessário para a integração Bubblewrap.
- wayland-protocols exporta metadados/XML necessários à detecção CMake.

Os arquivos globais upstream permanecem inalterados. O resolvedor ROCKNIX deve selecionar a receita de projeto com precedência; validar o caminho resolvido antes de atualizar o pin do upstream.

## Estado de disponibilidade

No checkout auditado, `build.ROCKNIX-RK3326.aarch64/.stamps` continha apenas `toolchain`, `glibc` e `libxcrypt`. O sysroot tinha 129 MiB e o inventário WPE apontou 99 itens faltantes. O staging `install_pkg` continha `glibc-2.44` e `libxcrypt-4.5.2` (ELFs AArch64), não WPE nem launcher.

Portanto, o grafo de receitas está descrito, mas a closure de target não está pronta. O build deve parar em erro de dependência; não marcar sucesso com base apenas em `PKG_NAME`, metadata ou stamp da toolchain.
