# Fire4Nix — receitas experimentais ROCKNIX

Este diretório contém **rascunhos de receitas package.mk** para integrar o WPE WebKit 2.54.5 ao build system ROCKNIX (RK3326/AArch64).

**Importante:** os arquivos ainda não foram compilados no toolchain ROCKNIX. Não copie para o R36H e não execute `scripts/install` no dispositivo. As receitas são para uma cópia de trabalho do repositório ROCKNIX em um host Linux compatível.

## Destino no checkout ROCKNIX

Copiar cada arquivo para o caminho correspondente:

- `packages/security/libtasn1/package.mk`
- `packages/network/libpsl/package.mk`
- `packages/network/glib-networking/package.mk`
- `packages/web/libsoup/package.mk`

Os diretórios podem ser criados se ainda não existirem. O resolvedor ROCKNIX indexa a árvore `packages/` e permite construir dependências por `PKG_DEPENDS_TARGET`.

## Dependências já existentes que as receitas reutilizam

- `glib` 2.89.3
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
5. Depois de fechar essas quatro, adicionar a receita WPE WebKit 2.54.5.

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

Os SHA-256 das quatro fontes foram conferidos e estão registrados em `docs/WPE-ARM64-RESEARCH.md`. O host de build ainda deve verificar os arquivos efetivamente baixados antes da compilação.

**Estado atual:** receitas experimentais escritas, sem compilação; não instaladas no ROCKNIX nem no R36H.
