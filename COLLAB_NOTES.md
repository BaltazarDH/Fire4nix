# Fire4Nix collaboration notes

## Resultado da publicação do workflow

- Commit `275d7d85edd557697d6d5a5c716050c3b5cfb966520a667991939ff1a7abdea1` e follow-up `19b4c2826745a42881d067925f554d4cee7c443690809aa333dd1df37e9a86e2` foram enviados e conferidos em `origin/feature/ssh-deploy-rocknix`.
- Os pushes iniciaram os runs `49618661222` e `49619068740`; ambos terminaram com zero jobs e sem logs. Nenhum trouxe evidência de build ou artifact.
- A configuração final adiciona validação de ref ROCKNIX e limita o paralelismo do build. O relatório final registra o run mais recente e todos os commits.

## Sincronização e continuidade — auditoria iniciada em 2026-12-15 18:10 UTC

- Fire4Nix estava limpo e igual a `origin/feature/ssh-deploy-rocknix` no commit-base `986c535`; essa auditoria confirmou zero commits de divergência antes das alterações desta tarefa.
- ROCKNIX é `https://github.com/ROCKNIX/distribution.git`. O checkout local `next` está em `197692608a91c4c474266384ce7f198554867858`; `origin/next` avançou para `0ecdf311d929cd4ec16941c97835e1a8ecf38583` (dois commits). A única diferença de arquivo é o checksum de `mame-lr`; não afeta WPE.
- Não há alterações rastreadas locais do ROCKNIX. Os 13 arquivos não rastreados são os seis recipes, três fontes do launcher e quatro overrides do overlay; os 13 foram comparados com `packaging/rocknix/` e todos deram `MATCH`. Não foram removidos nem commitados no ROCKNIX.
- Toolchain local: GCC 16.2.0 `aarch64-rocknix-linux-gnu`; sysroot `build.ROCKNIX-RK3326.aarch64/toolchain/aarch64-rocknix-linux-gnu/sysroot`; stamps target apenas `toolchain`, `glibc`, `libxcrypt`.
- O stage de pacotes local tem somente `glibc-2.44` e `libxcrypt-4.5.2`; os ELF amostrados são AArch64. Não existe stage WPE/launcher, tarball WPE em `sources`, nem artefato GitHub WPE.
- Volume: 32 GiB, 1,7 GiB livres. Não executar build neste volume nem remover toolchain/sysroot. Docker não tem container ativo; imagem local é digest `sha256:c51ef6d26d4620534043ccccec76a8008bededcbb20998dfba239ed1b0dfce01`.
- O workflow anterior `49609927031` terminou em falha com zero jobs e sem logs. Dispatch manual do workflow retornou HTTP 403 para o token de integração. A causa de agendamento não foi exposta; isso não é falha de compilação.
- A partir deste snapshot, `docs/STATUS_COMPLETO.md`, `docs/BUILD_REPRODUCIBLE.md`, `docs/DEPENDENCIES_ROCKNIX.md` e `docs/RELATORIO_SYNCHRONIZACAO.md` são os documentos de continuidade. O relatório registra commits e arquivos publicados.
- Próxima ação técnica: runner autorizado com pelo menos 35 GiB livres; selecionar `fire4nix-launcher` e o pin ROCKNIX acima no workflow; exigir `AARCH64_ARTIFACT_VALIDATION=PASS` e auditar o artifact antes de qualquer teste de dispositivo.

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

The ordered commands, prerequisite gates, artifact checks, and AArch64 verification are in `packaging/rocknix/README.md` and `docs/BUILD_REPRODUCIBLE.md`. Run only on a Linux/Docker runner with at least the 35 GiB gate. No existing container is available in the current environment.

```sh
cd /workspaces/rocknix-distribution
PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build libtasn1
```

This command was not run. Each later package command in the documented sequence is also pending. Do not run `make clean`, `make docker-RK3326`, or `scripts/install`.


## CI recovery — 2026-12-15 (run #15)

- Default-branch workflow: `.github/workflows/rocknix-wpe-build.yml` is now present on `main`, enabling `workflow_dispatch` as required by GitHub. Main workflow commit: `e3eff59e5fe80702de2a167ba15ba48466ce2765fac0c95135f22704bea105b1`.
- Root cause of the previous zero-job pattern: the job-level `env` referenced `${{ runner.temp }}`, but GitHub's context-availability table does not allow the `runner` context in `jobs.<job_id>.env`. The workflow now exports `ROCKNIX_DIR=$RUNNER_TEMP/ROCKNIX` from the first runtime step via `GITHUB_ENV`.
- The repository uses Git's SHA-256 object format. The old pinned `actions/checkout` v4.2.2 initialized SHA-1 and failed with `mismatched algorithms: client sha1; server sha256`. Updated to immutable `actions/checkout` v6.0.3 commit `df4cb1c069e1874edd31b4311f1884172cec0e10`, which includes SHA-256 checkout support.
- Feature branch CI fix commit: `69c1394f75f80e883be39d17a30dad333d2ee07b2856de5cb83032386fab3497`.
- Run #15: `49621388281`, job `152817352294`. Checkout Fire4Nix and immutable SHA verification passed. The job is currently in runner preparation; no package build or artifact is confirmed yet.
- Runs #13 (`49621039500`) and #14 (`49621232403`) are diagnostic failures only; neither reached package build.

## CI failure analysis and correction — 2026-12-16

- Run #15 (49621388281, job 152817352294) completed with failure in the package-build step. Checkout, immutable revision verification, host static tests, ROCKNIX checkout/overlay, builder pull, and the 35 GiB runner-space gate all passed.
- The published diagnostic artifact contains build-metadata.json and rocknix-build.log; it contains no validated package stage. Metadata records Fire4Nix 69c1394f75f80e883be39d17a30dad333d2ee07b2856de5cb83032386fab3497, ROCKNIX 197692608a91c4c474266384ce7f198554867858, RK3326/AArch64, package fire4nix-launcher.
- Fatal log: Error - multiple package folders for package icu. Fire4Nix overlay created projects/ROCKNIX/packages/devel/icu, but the pinned ROCKNIX source already contains projects/ROCKNIX/packages/textproc/icu. The stock project recipe already unsets PKG_BUILD_FLAGS; the extra override was unnecessary and caused duplicate package-name resolution.
- Corrected on the existing feature branch: removed the ICU copy/preflight entries from packaging/rocknix/apply-overlay.sh, deleted the redundant ICU override file, and updated both overlay READMEs to document the stock ICU path. The overlay now carries three project overrides, not four.
- Download timeout warnings for xorg.freedesktop.org appeared earlier in the log, but the explicit fatal resolver error was the duplicate ICU package. Reassess network failures only if they become fatal after the resolver fix.
- Next: verify the pushed branch contents and run a single new CI build. Do not run concurrently. The next build must get beyond package resolution, then inspect the first actual compile failure or package stage. No WPE browser success is established.

## Validador de artefatos — 2026-12-16

- Commit `b495bdd12b70c10564c31188aff900ce7b075609409f85284c37750d41eb7447` corrige `require_file()` em `packaging/rocknix/validate-wpe-artifacts.sh`: remove o pipeline `find | grep -q`, que podia produzir falso negativo sob `set -o pipefail` quando grep encerrava antes de find.
- A alteração foi conferida novamente no GitHub; o conteúdo remoto contém a busca por `find -print -quit` e teste explícito de string vazia.
- A consulta de runs associadas ao commit retornou lista vazia. Portanto, ainda não há evidência de que o push tenha iniciado um runner. Não declarar build nem artifact.
- Próxima ação: verificar o agendamento/permite Actions para a branch e executar um único build direcionado de `fire4nix-launcher` no runner autorizado com pelo menos 35 GiB livres. Depois inspecionar log, metadata, validação ELF e artifact. O teste R36H continua bloqueado até haver pacote validado.
