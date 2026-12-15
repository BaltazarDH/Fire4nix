# Estado completo do Fire4Nix

## Resumo executivo

Fire4Nix é um navegador/shell de interface leve para ROCKNIX em portáteis RK3326, com alvo R36H/R36S. O repositório tem a interface HTML/JavaScript, scripts de seleção/diagnóstico de motores e um launcher nativo experimental para WPEPlatform. O WPE WebKit 2.54.5 **ainda não foi compilado** neste projeto; não há pacote Fire4Nix/WPE instalável nem artefato CI disponível.

Esta auditoria partiu do commit Fire4Nix `986c535` na branch `feature/ssh-deploy-rocknix`. A sincronização publicada inclui `275d7d85edd557697d6d5a5c716050c3b5cfb966520a667991939ff1a7abdea1` e `19b4c2826745a42881d067925f554d4cee7c443690809aa333dd1df37e9a86e2`; o relatório registra os detalhes. Nenhuma alteração local do ROCKNIX foi perdida ou removida.

## Arquitetura e instalação pretendida

- `Fire4Nix.sh` é o entrypoint do shell; `scripts/fire4nix-check.sh`, `scripts/fire4nix-launch.sh` e `scripts/fire4nix-session.sh` fazem diagnóstico, seleção de motor e ciclo de vida da sessão.
- `ui/home.html` contém a interface inicial e `input/fire4nix.gptk` o perfil lógico de controle.
- O launcher WPE em C usa WebKit/WPEPlatform 2.54+, seleciona Wayland, solicita fullscreen e carrega uma URL. A interface principal ainda não foi integrada a esse launcher mínimo.
- A receita `fire4nix-launcher` instala o binário em `/storage/Fire4Nix/bin/fire4nix-launcher` e o wrapper em `/usr/bin/fire4nix-browser`.
- O wrapper configura `WPE_PLATFORM=wayland`, `GIO_EXTRA_MODULES`, `LD_LIBRARY_PATH` e diretórios XDG sob `/storage/Fire4Nix`.
- O CMake configura os subprocessos WPE em `/storage/Fire4Nix/libexec/` e caminhos absolutos de Bubblewrap/`xdg-dbus-proxy` em `/storage/Fire4Nix/bin/`.

O rootfs do aparelho deve continuar sendo a fonte das bibliotecas de plataforma EGL/GLES, GBM, DRM, Wayland e Mali. Não se deve empacotar cópias genéricas dessas bibliotecas dentro do bundle.

## Plataforma e stack gráfico

O objetivo de compilação é `PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64`. A receita escolhe WPEPlatform Wayland com GPU process, GBM e libdrm; DRM/KMS direto e headless ficam desabilitados. A mídia/GStreamer permanece desabilitada no primeiro perfil.

O diagnóstico físico previamente registrado em [README.md](../README.md) observou no R36H uma sessão Sway 1.11/Wayland, painel 640x480, DRM `rockchip-drm`, Mali-G31 e benchmark `glmark2-es2-wayland` com OpenGL ES 3.2. Isso confirma um caminho gráfico Wayland/EGL/GLES no momento daquele teste; **não** confirma WPE, aceleração de páginas web, sandbox ou HTTPS. Repetir e validar o caminho no R36H/R36S depois da compilação.

## ROCKNIX, toolchain e sysroot

- Repositório: `https://github.com/ROCKNIX/distribution.git`.
- Checkout local auditado: branch `next`, commit `197692608a91c4c474266384ce7f198554867858`.
- Na auditoria, `origin/next` era `0ecdf311d929cd4ec16941c97835e1a8ecf38583`, dois commits à frente. A única diferença de arquivos entre as revisões era `projects/ROCKNIX/packages/emulators/libretro/mame-lr/package.mk`, sem relação com Fire4Nix.
- Toolchain local: GCC `16.2.0`, target `aarch64-rocknix-linux-gnu`.
- Sysroot: `build.ROCKNIX-RK3326.aarch64/toolchain/aarch64-rocknix-linux-gnu/sysroot`.
- Stamps de target observados: apenas `toolchain`, `glibc` e `libxcrypt`. O inventário `check-wpe-sysroot.sh` reportou 99 itens ausentes.
- O `install_pkg` local contém somente `glibc-2.44` e `libxcrypt-4.5.2`; os ELF amostrados são AArch64. Não contém WPE, launcher, TLS de GIO nem o closure de runtime.
- O volume de trabalho tinha 1,7 GiB livres, insuficientes para o gate de 35 GiB do workflow. Não se apagou nem limpou a toolchain/sysroot.

A imagem Docker local `ghcr.io/rocknix/rocknix-build` foi identificada pelo digest `sha256:c51ef6d26d4620534043ccccec76a8008bededcbb20998dfba239ed1b0dfce01`. Não havia container ativo. O workflow usa esse digest para não depender de `latest`.

## Receitas e dependências

O overlay Fire4Nix contém seis receitas (`libtasn1`, `libpsl`, `glib-networking`, `libsoup`, `wpewebkit`, `fire4nix-launcher`) e quatro overrides ROCKNIX para ICU, HarfBuzz ICU, libseccomp e wayland-protocols. A comparação arquivo-a-arquivo confirmou que os 13 arquivos não rastreados no checkout ROCKNIX são cópias idênticas dos 13 arquivos versionados em `packaging/rocknix/`.

As receitas existem, mas não estão construídas para o target neste sysroot. Versões, dependências, checksums declarados e razões dos overrides estão em [DEPENDENCIES_ROCKNIX.md](DEPENDENCIES_ROCKNIX.md).

## Build, deploy e validação

- Aplicação do overlay: `packaging/rocknix/apply-overlay.sh`.
- Inventário de sysroot: `packaging/rocknix/check-wpe-sysroot.sh`; é diagnóstico de presença e pode retornar código 0 mesmo com itens ausentes.
- Validação de artefatos AArch64: `packaging/rocknix/validate-wpe-artifacts.sh`.
- Build reproduzível por pacote: [BUILD_REPRODUCIBLE.md](BUILD_REPRODUCIBLE.md) e `.github/workflows/rocknix-wpe-build.yml`.
- Deploy de scripts do projeto por SSH: `deploy/fire4nix-deploy-ssh.sh`; instalador online de código: `deploy/fire4nix-install-online.sh`. Nenhum deles instala o pacote WPE nem foi usado nesta auditoria.
- Teste host-side existente: `sh tests/test_launcher.sh`. Não testa renderização WPE nem hardware.

Os runs `49618661222` e `49619068740` após a publicação terminaram sem jobs/logs; o dispatch manual anterior foi negado por HTTP 403 ao token de integração. Não há artefato WPE publicado. A causa de não agendamento não foi exposta pela API disponível e não deve ser apresentada como falha de compilação.

## Fatos confirmados e pendências

**Confirmado:** branch Fire4Nix estava sincronizada no início da tarefa; o commit ROCKNIX local e o commit remoto de `next`; 13/13 overlay files idênticos; GCC AArch64 16.2.0 disponível; artefatos AArch64 da base glibc/libxcrypt; interface gráfica Wayland/GLES previamente observada no R36H; hashes declarados nas receitas.

**Não confirmado:** build real WPE AArch64; closure ELF/ABI completo; pacote instalável; runtime WPEWebProcess/WPENetworkProcess/WPEGPUProcess; Bubblewrap e proxy no bundle; TLS/HTTPS; execução do launcher; integração da UI; teste no R36S; estabilidade/performance em sessão prolongada.

## Próxima etapa técnica exata

1. Habilitar um runner GitHub Actions autorizado para este repositório ou usar runner Linux compatível com Docker e **pelo menos 35 GiB livres após checkout e pull da imagem**.
2. Na branch existente, executar o workflow **Fire4Nix ROCKNIX WPE cross-build** com `package=fire4nix-launcher` e `rocknix_ref=197692608a91c4c474266384ce7f198554867858`.
3. Exigir o passo `AARCH64_ARTIFACT_VALIDATION=PASS` e guardar o artefato com metadata/log. Se o runner não produzir jobs, resolver primeiro a permissão/configuração de Actions; não interpretar isso como compilação.
4. Auditar closure/ABI e montar o bundle privado sem substituir bibliotecas gráficas do firmware. Só depois planejar teste físico, sem instalar automaticamente.

Os comandos reproduzíveis e critérios de aceitação estão em [BUILD_REPRODUCIBLE.md](BUILD_REPRODUCIBLE.md).


## Atualização CI — recuperação do workflow (2026-12-15)

O workflow foi corrigido em duas etapas após inspeção dos logs dos runs:

- Removido o uso inválido de `${{ runner.temp }}` no `env` do job; agora `ROCKNIX_DIR` é exportado no primeiro step via `GITHUB_ENV`.
- Confirmado que o repositório Fire4Nix usa Git SHA-256. A action antiga checkout v4.2.2 falhava com `mismatched algorithms: client sha1; server sha256`. Atualizada para checkout v6.0.3, commit `df4cb1c069e1874edd31b4311f1884172cec0e10`.
- O workflow foi publicado também em `main` para suportar `workflow_dispatch`.
- Run #15 `49621388281`: checkout e verificação de commit passaram; na última consulta o runner ainda estava na etapa de preparação. **Ainda não há confirmação de build WPE, validação AArch64 ou artifact.**

Consulte [COLLAB_NOTES.md](../COLLAB_NOTES.md) e [RELATORIO_SYNCHRONIZACAO.md](RELATORIO_SYNCHRONIZACAO.md) para commits e logs de diagnóstico.
