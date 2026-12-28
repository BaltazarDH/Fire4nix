# Relatório de sincronização Fire4Nix/GitHub

## 1. Commit publicado

- Branch: `feature/ssh-deploy-rocknix`.
- Commit principal desta sincronização: `275d7d85edd557697d6d5a5c716050c3b5cfb966520a667991939ff1a7abdea1` (`ci: make ROCKNIX WPE builds reproducible`).
- Follow-up publicado: `19b4c2826745a42881d067925f554d4cee7c443690809aa333dd1df37e9a86e2` (`ci: bound ROCKNIX package build resources`). O push foi confirmado por `git ls-remote`; o hash remoto correspondeu ao `HEAD` local. Este relatório é adicionado em commit documental filho na mesma branch.
- Commits técnicos relevantes anteriores: `d6e023ae7d2c84d913317461aa095f72cd2d9bf546a36feb01768b05acb9d7cf` (paths/dependencies do launcher/WPE) e `af53d7c63ad3985791c5734f767ebc7d13429db18119210647eee36479cf0be0` (auditoria de runtime e build incremental).

## 2. Branch sincronizada

Antes das alterações desta tarefa, Fire4Nix estava limpo e `HEAD` era igual a `origin/feature/ssh-deploy-rocknix` em `986c535`. O commit principal `275d7d8` foi enviado à branch existente; não foram criadas branches nem PRs.

ROCKNIX permanece no checkout local `next` em `197692608a91c4c474266384ce7f198554867858`. O remoto `next` consultado está em `0ecdf311d929cd4ec16941c97835e1a8ecf38583`, dois commits à frente. A única diferença de arquivo entre essas revisões é `projects/ROCKNIX/packages/emulators/libretro/mame-lr/package.mk`, uma atualização de checksum sem relação com WPE. Não atualizei nem alterei o checkout ROCKNIX.

## 3. Arquivos adicionados/modificados

No commit principal `275d7d8`:

- Modificado: `.github/workflows/rocknix-wpe-build.yml`.
- Adicionado: `packaging/rocknix/validate-wpe-artifacts.sh`.
- Atualizados: `COLLAB_NOTES.md`, `README.md`, `packaging/rocknix/README.md`.
- Adicionados: `docs/STATUS_COMPLETO.md`, `docs/BUILD_REPRODUCIBLE.md`, `docs/DEPENDENCIES_ROCKNIX.md`.

No follow-up `19b4c28`, foram atualizados o workflow, `COLLAB_NOTES.md`, `docs/BUILD_REPRODUCIBLE.md`, `docs/STATUS_COMPLETO.md` e `packaging/rocknix/README.md` para validar refs de origem, limitar paralelismo e registrar o estado pós-push. Este arquivo é o complemento documental publicado em commit filho.

As seis receitas, quatro overrides e três arquivos-fonte do launcher estavam versionados no Fire4Nix antes desta tarefa. O checkout ROCKNIX ainda contém essas 13 cópias como arquivos não rastreados; não as removi nem as adicionei ao índice do ROCKNIX.

## 4. Alterações recuperadas do ROCKNIX

Não havia alterações ROCKNIX exclusivas a transferir: os 13 arquivos não rastreados foram comparados byte a byte com as fontes em `packaging/rocknix/` e todos deram `MATCH`. Os overrides de ICU, HarfBuzz ICU, libseccomp e wayland-protocols estão versionados como overlays de projeto e incluem as receitas upstream originais; não há edição rastreada das receitas globais ROCKNIX.

O documento [DEPENDENCIES_ROCKNIX.md](DEPENDENCIES_ROCKNIX.md) registra URL, branch, commits, diferenças de upstream, receitas, versões e hashes declarados. Nenhuma alteração necessária ficou não publicada em Fire4Nix no instante da auditoria; o diff local foi commitado.

## 5. Testes executados

**Passaram:**

- `git diff --check`.
- `bash -n` no validador de artefatos e wrapper; `sh -n` nos scripts de overlay e inventário.
- `sh tests/test_launcher.sh`.
- Parse YAML do workflow e `bash -n` nos sete blocos `run`.
- Aplicação do overlay em um checkout ROCKNIX temporário: 13 arquivos copiados.
- Dependências diretas WPE comparadas aos `PKG_NAME` das receitas no commit ROCKNIX fixado.
- Validador exercitado com ELF AArch64 real (objeto mínimo produzido pelo GCC cruzado) e ELF x86_64; aceitou o primeiro e rejeitou o segundo.
- Validador executado contra o stage local real: recusou corretamente porque não existe o stage `fire4nix-launcher-0.1.0`.

O inventário do sysroot ainda reporta `PRESENCE_CHECK=INCOMPLETE`, 99 itens ausentes. Não foi executado build de pacote, build de imagem, `make clean`, instalação no dispositivo nem teste WPE.

## 6. Situação do workflow

O workflow foi tornado mais reproduzível: pins imutáveis para actions, imagem Docker e ROCKNIX; opção de pacote/ref; overlay aplicado em checkout limpo; somente as variáveis de build necessárias passam ao container; gate de 35 GiB após checkout e pull; log e provenance; validação AArch64 antes de declarar sucesso; artifact com staging apenas após validação.

As execuções automáticas dos commits principais/follow-up foram [run 49618661222](https://github.com/BaltazarDH/Fire4nix/actions/runs/49618661222) e [run 49619068740](https://github.com/BaltazarDH/Fire4nix/actions/runs/49619068740). Ambas terminaram em falha com **zero jobs e sem logs**. Runs anteriores também falharam antes de expor jobs. O dispatch manual anterior recebeu HTTP 403 (`Resource not accessible by integration`). A causa de não agendamento/permissão não foi revelada pela API disponível. Isso não é evidência de falha de compilação nem de sucesso do novo job.

O workflow ainda precisa de um runner autorizado para executar e produzir evidência. A configuração do repositório/GitHub que permite agendar jobs não pôde ser alterada com o token disponível.

## 7. Artefatos disponíveis

- Nenhum artifact WPE/Fire4Nix foi publicado no GitHub.
- O `install_pkg` local contém somente `glibc-2.44` e `libxcrypt-4.5.2`; os ELF amostrados são AArch64, mas são artefatos-base da toolchain, não o navegador.
- Não há `libWPEWebKit-2.0`, `libWPEPlatform-2.0`, subprocessos WPE, launcher AArch64 nem bundle instalável confirmados.

## 8. Pendências reais

- Espaço do Codespace: 1,7 GiB livres em volume de 32 GiB; abaixo do gate de 35 GiB. Nenhum arquivo/toolchain/sysroot foi apagado.
- Nenhum container ROCKNIX está ativo. A imagem local existe, identificada pelo digest registrado em `docs/BUILD_REPRODUCIBLE.md`.
- Sysroot sem a maior parte do grafo WPE; apenas stamps de `toolchain`, `glibc` e `libxcrypt`.
- Scheduling/dispatch de GitHub Actions não funcional com a permissão/token observado.
- Sem build WPE AArch64, closure ELF/ABI, pacote instalável, staging do TLS GIO, Bubblewrap/`xdg-dbus-proxy`, teste HTTPS ou teste do launcher em R36H/R36S.
- O hardware R36H tinha Wayland/Sway e renderização GLES observados em diagnóstico anterior; isso não comprova integração WebKit. R36S e runtime do navegador ainda requerem validação.

## 9. Próximo passo exato pelo GitHub

Em um runner GitHub Actions autorizado (ou runner Linux x86_64 compatível) com pelo menos 35 GiB livres após checkout e pull do container:

1. Executar **Fire4Nix ROCKNIX WPE cross-build** na branch `feature/ssh-deploy-rocknix`.
2. Selecionar `package=fire4nix-launcher` e `rocknix_ref=197692608a91c4c474266384ce7f198554867858`.
3. Exigir `AARCH64_ARTIFACT_VALIDATION=PASS`, conferir `build-metadata.json` (commits, target `aarch64-rocknix-linux-gnu`, imagem) e baixar o artifact do run.
4. Auditar closure/ABI e montar o bundle sem copiar bibliotecas EGL/GLES/GBM/Wayland/DRM/Mali do sistema. Não instalar no dispositivo até validações de TLS, sandbox, Wayland e processos.

Se o workflow novamente falhar sem jobs, o bloqueio é no agendamento/permissão do GitHub: habilitar Actions para runner autorizado é pré-requisito; repetir o build no Codespace atual não é seguro.


## Correções posteriores — recuperação do GitHub Actions (2026-12-15)

A auditoria posterior encontrou duas incompatibilidades no workflow, ambas confirmadas pelos logs:

1. `runner.temp` estava referenciado no `env` do job, onde o contexto `runner` não é permitido. O caminho `ROCKNIX_DIR` passou a ser definido na primeira etapa usando a variável de ambiente do runner e exportado via `GITHUB_ENV`. O job passou a ser criado.
2. O repositório Fire4Nix usa object format SHA-256 (IDs de 64 caracteres), mas `actions/checkout` v4.2.2 inicializava o repositório local em SHA-1. O log confirmou `fatal: mismatched algorithms: client sha1; server sha256`. A action foi atualizada para o commit imutável v6.0.3 `df4cb1c069e1874edd31b4311f1884172cec0e10`, que adiciona suporte a SHA-256.

O workflow foi copiado para `main` para habilitar `workflow_dispatch` (commit `e3eff59e5fe80702de2a167ba15ba48466ce2765fac0c95135f22704bea105b1`) e atualizado na branch de desenvolvimento (commit `69c1394f75f80e883be39d17a30dad333d2ee07b2856de5cb83032386fab3497`).

Run #15 `49621388281`: `Checkout Fire4Nix` e `Verify immutable Fire4Nix revision` passaram. Na última verificação, o job `152817352294` ainda executava a preparação do runner. Não há confirmação de build WPE ou artefato até que as etapas de build e validação concluam.
