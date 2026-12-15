# Fire4Nix collaboration notes

## Estado da auditoria — 2026-12-15 17:56 UTC

- Fire4Nix está em `feature/ssh-deploy-rocknix`, limpo e sincronizado com `origin` no commit `af53d7c`.
- ROCKNIX está em `next`; as receitas/overrides Fire4Nix continuam como arquivos não rastreados nessa cópia, sem alterações feitas nesta auditoria.
- O volume de 32 GiB tem 1,7 GiB livres. Não foi removido nenhum arquivo e nenhum build foi iniciado.
- `docker ps -a` não mostra container existente. A imagem `ghcr.io/rocknix/rocknix-build:latest` executa um shell, mas a imagem isolada não contém CMake/Ninja/Bison/Flex nem o cross-compiler; não é um container de build já configurado.
- O cross-compiler AArch64 do checkout ROCKNIX continua disponível no host (GCC 16.2.0) e aponta para o sysroot esperado, mas o inventário retorna `PRESENCE_CHECK=INCOMPLETE` com 99 itens ausentes e não há stamps das dependências WPE.
- A conferência de `PKG_NAME` confirmou que todos os identificadores de dependências diretas declarados na receita WPE têm receitas ROCKNIX. Isso não prova que estejam compiladas nem presentes no sysroot.
- O workflow GitHub teve sete runs de push encerrados imediatamente, sem jobs ou logs. O disparo manual do alvo `wpewebkit` foi negado com HTTP 403 (`Resource not accessible by integration`); nenhum runner ou artefato foi obtido.
- `git diff --check`, verificações de sintaxe shell, paridade das seis receitas copiadas e `sh tests/test_launcher.sh` passaram. Esses testes não compilam o WPE.
- Resultado: nenhuma compilação WPE AArch64, nenhum pacote instalável e nenhum artefato foram produzidos. Manter o gate de pelo menos 35 GiB livres e não executar `make clean`, build de imagem ou instalação no aparelho.

## Snapshot — 2026-12-15 (final pre-build audit)

- Fire4Nix: branch `feature/ssh-deploy-rocknix`; remote branch was fetched and had no divergence at this snapshot.
- ROCKNIX: branch `next`; Fire4Nix overlay files remain untracked in that checkout. Do not stage them there as part of the Fire4Nix commit.
- At this earlier snapshot, the `ecstatic_ptolemy` build container (`ghcr.io/rocknix/rocknix-build:latest`) was active. It is not present in the current Docker inventory; see the audit above.

## Toolchain evidence

- `toolchain/build_target` stamp: 2026-12-15 10:21.
- GCC wrapper reports GCC 16.2.0 and target `aarch64-rocknix-linux-gnu`; `-print-sysroot` points to `build.ROCKNIX-RK3326.aarch64/toolchain/aarch64-rocknix-linux-gnu/sysroot`.
- The target sysroot has glibc headers, `libc.so`, and `crt1.o`. Binutils assembler and linker are present.
- OpenSSL 3.6.3 and `openssl/build_host` are host-side only; no target OpenSSL build was observed.
- WPE dependencies are not ready in the sysroot: `glib-2.0.pc`, `freetype2.pc`, EGL/GBM/libdrm headers were absent during inspection.
- Configure logs exist at:
  - `build/gcc-16.2.0/.x86_64-linux-gnu-bootstrap/gcc/config.log`
  - `build/gcc-16.2.0/.x86_64-linux-gnu/gcc/config.log`
  - `build/binutils-2.47/.x86_64-linux-gnu/binutils/config.log`
- They contain expected failed configure feature probes, but no `configure: error:` diagnostic. No aggregate package-build log was identified.
- The aggregate toolchain stamp and usable cross-compiler indicate the base toolchain is built; this does not establish that WPE or its dependency graph is complete.
- The read-only `check-wpe-sysroot.sh` inventory reported `PRESENCE_CHECK=INCOMPLETE` with 99 missing entries; GLib, FreeType, HarfBuzz, ICU, EGL, GBM, libdrm, WPE and GIO TLS artifacts are not in the sysroot. The inventory was extended to check the required FreeType and EGL headers/library metadata.
- The only target stamps relevant to the base toolchain are toolchain/glibc-related; none of the WPE dependency packages has a target stamp. The shared sysroot is about 129 MiB.
- `/workspaces` has only 1.1 GiB free on a 32 GiB volume (97% used). The existing CI gate requires at least 35 GiB free for a targeted WPE dependency build; this is a minimum safeguard, not a proven upper bound. Do not start package builds until space is increased.

## Changes in this recovery

- Added the required `freetype` target dependency and `LIBEXEC_INSTALL_DIR=/storage/Fire4Nix/libexec` to the WPE recipe.
- Changed the launcher Makefile to support `BINDIR`; its ROCKNIX package recipe now stages the launcher in `/storage/Fire4Nix/bin`, matching the runtime wrapper. The wrapper remains the `/usr/bin/fire4nix-browser` entry point.
- Removed the misleading `WEBKIT_EXEC_PATH` export from the launcher and wrapper. Production subprocesses resolve through `PKGLIBEXECDIR`, compiled from the explicit `LIBEXEC_INSTALL_DIR=/storage/Fire4Nix/libexec`.
- Added `wpe-platform-2.0` to the launcher's pkg-config modules. The exact upstream 2.54.5 header exposes `webkit_web_view_get_wpe_view()` and includes WPEPlatform; `wpe-platform-2.0.pc` supplies the platform header flags, while `gio-unix-2.0` supplies `g_unix_signal_add()`.
- Confirmed GIO's default module directory comes from `gio-2.0.pc` as `${libdir}/gio/modules` (ROCKNIX target path `/usr/lib/gio/modules`). GLib 2.89.3 scans directories in `GIO_EXTRA_MODULES`; the wrapper's private path works only after the GnuTLS module is copied there.
- Mirrored the WPE recipe, launcher recipe, and launcher Makefile changes in the existing untracked overlay files in `/workspaces/rocknix-distribution`; unrelated untracked overlay files were left untouched.
- The private runtime bundle is not complete: no staged GIO TLS module, Bubblewrap, xdg-dbus-proxy, or private non-graphics runtime dependency closure has been verified. System Mali/EGL/GLES/GBM/Wayland/DRM libraries must not be copied into the private bundle.

## Validation and pending work

- `sh tests/test_launcher.sh`: PASS (launcher shell suite; not the WPE C binary).
- `git diff --check`, shell syntax checks, overlay-copy comparisons, and the launcher install dry-run: PASS. The dry-run target is `${DESTDIR}/storage/Fire4Nix/bin/fire4nix-launcher`.
- Exact WPE 2.54.5 upstream sources confirm the Wayland/GPU/GBM/libdrm and sandbox options, process names/install directory, API declarations, and pkg-config modules.
- The `check-wpe-sysroot.sh` result is a diagnostic inventory only; it is incomplete and confirms that a WPE build should not start yet.
- No ROCKNIX package build, full image build, `make clean`, device installation, or R36H runtime test was run.
- Still pending: build package dependencies; audit the resulting AArch64 ELF closure; assemble the private bundle without system graphics libraries; verify Bubblewrap and xdg-dbus-proxy paths; test GIO TLS/HTTPS, Wayland/EGL/Mali and all WPE subprocesses on an R36H.
- The successful static checks do not establish browser functionality on the hardware.

## Manual incremental continuation

The ordered commands, prerequisite gates, artifact checks, and AArch64 verification are in `packaging/rocknix/README.md`. Run only after expanding available storage to at least the existing 35 GiB CI gate. The first package command, inside the existing container, is:

```sh
cd /workspaces/rocknix-distribution
PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build libtasn1
```

This command was not run. Each later package command in the documented sequence is also pending. Do not run `make clean`, `make docker-RK3326`, or `scripts/install`.
