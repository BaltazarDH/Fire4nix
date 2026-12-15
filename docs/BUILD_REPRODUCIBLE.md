# Build ROCKNIX reproduzível sem Codespace

Este procedimento constrói **um pacote e seu grafo de dependências**, nunca a imagem completa do ROCKNIX. Não execute `make clean`, `make docker-RK3326` nem `scripts/install`.

## Requisitos do host

- Linux x86_64 com Docker/BuildKit e acesso ao GitHub/GHCR.
- Pelo menos **35 GiB livres depois** de obter o checkout ROCKNIX, aplicar o overlay e puxar a imagem; o mínimo é um gate conservador, não garantia de espaço final.
- `git`, Bash, `tar`, `gzip`, `file`, `readelf`, Python 3 e utilitários POSIX.
- Docker daemon utilizável pelo usuário atual.
- Para o comando ROCKNIX alvo: projeto `ROCKNIX`, device `RK3326`, arquitetura `aarch64`.

O host atual tinha somente 1,7 GiB livres; não use esse Codespace para iniciar o build.

## Pins auditados

- ROCKNIX: `https://github.com/ROCKNIX/distribution.git`, commit `197692608a91c4c474266384ce7f198554867858` (checkout local usado e pin padrão do workflow).
- Imagem de build: `ghcr.io/rocknix/rocknix-build@sha256:c51ef6d26d4620534043ccccec76a8008bededcbb20998dfba239ed1b0dfce01` (Linux/amd64, digest observado localmente).
- Fire4Nix: branch `feature/ssh-deploy-rocknix`; use o commit publicado indicado no `docs/RELATORIO_SINCRONIZACAO.md` para reprodução byte a byte.
- Fontes de pacote: URLs e `PKG_SHA256` nos recipes em `packaging/rocknix/packages/`.

O pin ROCKNIX é intencional: em 2026-12-15 o upstream `next` avançou dois commits desde a cópia auditada, com uma única alteração não relacionada em `mame-lr`. Para avaliar outro upstream, especifique seu ref no workflow e confirme que não introduziu destinos conflitantes com o overlay.

## Preparar checkout limpo

```sh
git clone --branch feature/ssh-deploy-rocknix https://github.com/BaltazarDH/Fire4nix.git Fire4nix
git -C Fire4Nix rev-parse HEAD

git clone --filter=blob:none --no-checkout https://github.com/ROCKNIX/distribution.git ROCKNIX
git -C ROCKNIX fetch --no-tags --depth=1 origin 197692608a91c4c474266384ce7f198554867858
git -C ROCKNIX checkout --detach FETCH_HEAD

sh Fire4Nix/packaging/rocknix/apply-overlay.sh "$PWD/ROCKNIX"
```

`apply-overlay.sh` verifica todos os destinos antes de copiar e recusa sobrescrita. Não executar sobre um checkout já contendo o overlay; use um checkout limpo ou compare/integre manualmente.

## Build incremental por pacote

O resolvedor ROCKNIX constrói as dependências do alvo e usa stamps válidos que já existam naquele checkout. No runner efêmero desta receita, cada execução parte de um clone limpo; não há cache de sysroot entre execuções. O processo é incremental **por pacote, sem imagem/distribuição completa**, mas não promete reutilização entre runs do GitHub Actions.

```sh
cd ROCKNIX
ROCKNIX_BUILDER='ghcr.io/rocknix/rocknix-build@sha256:c51ef6d26d4620534043ccccec76a8008bededcbb20998dfba239ed1b0dfce01'
BUILD_PACKAGE=fire4nix-launcher

docker run --init --rm \
  --user "$(id -u):$(id -g)" \
  --env PROJECT=ROCKNIX \
  --env DEVICE=RK3326 \
  --env ARCH=aarch64 \
  --env BUILD_DIR="$PWD" \
  --env BUILD_PACKAGE="$BUILD_PACKAGE" \
  --env CONCURRENCY_MAKE_LEVEL=2 \
  --env CONCURRENCY_LOAD=3 \
  --volume "$PWD:$PWD" \
  --workdir "$PWD" \
  "$ROCKNIX_BUILDER" \
  bash -lc './scripts/build "$BUILD_PACKAGE"'
```

Alvos aceitos pelo workflow: `libtasn1`, `libpsl`, `glib-networking`, `libsoup`, `wpewebkit` e `fire4nix-launcher`. Para continuar a árvore completa até o launcher, selecione `fire4nix-launcher`; o ROCKNIX resolve as dependências transitivas. Cada target deve falhar explicitamente se recipe, fonte, dependência ou espaço estiver faltando.

## Validar resultados

O build ROCKNIX usa `build.ROCKNIX-RK3326.aarch64/`. Depois do build:

```sh
Fire4Nix/packaging/rocknix/validate-wpe-artifacts.sh \
  "$PWD/build.ROCKNIX-RK3326.aarch64" fire4nix-launcher
```

O validador exige o stage do pacote selecionado, rejeita qualquer ELF não-AArch64 em `install_pkg`, exige ao menos um ELF AArch64 no stage selecionado e, para `wpewebkit`/`fire4nix-launcher`, exige as bibliotecas WPE e os três subprocessos. Para o launcher exige ainda `storage/Fire4Nix/bin/fire4nix-launcher`. Resultado necessário: `AARCH64_ARTIFACT_VALIDATION=PASS`.

Isso prova formato/arquitetura dos arquivos staged, não link closure, ABI correta, TLS, sandbox, acesso Wayland ou runtime funcional. Continuam necessários `readelf -d`, auditoria de todas as dependências, carregamento HTTPS real e teste físico separado. Não instalar no dispositivo como parte do build.

O output principal é `build.ROCKNIX-RK3326.aarch64/install_pkg/`. O workflow arquiva esse stage com metadata contendo os commits Fire4Nix/ROCKNIX, pacote, arquitetura e digest do container; preserva o log mesmo em falha. O artifact expira após sete dias.

## GitHub Actions

Arquivo: `.github/workflows/rocknix-wpe-build.yml`.

1. Push de recipes/scripts do overlay na branch `feature/ssh-deploy-rocknix` inicia o alvo `fire4nix-launcher`.
2. `workflow_dispatch` permite escolher pacote e um `rocknix_ref`; o default é o commit auditado acima.
3. O runner limpa somente ferramentas pré-instaladas descartáveis do runner efêmero, baixa a imagem fixada e verifica espaço **depois** dos downloads.
4. O overlay é aplicado em clone limpo. O comando de build recebe somente PROJECT/DEVICE/ARCH/BUILD_DIR/BUILD_PACKAGE e limites de concorrência; não exporta todo o ambiente do runner para o container.
5. O job só passa depois da compilação, da validação ELF AArch64, da validação dos processos WPE quando aplicável e do empacotamento dos stages.
6. Logs, metadata e eventual tarball são publicados como artifact por sete dias, inclusive em falha sempre que os arquivos de saída tenham sido criados.

O workflow não remove dados do checkout ROCKNIX nem monta chaves SSH/segredos. O código de build é obtido por commits públicos fixados. Os runs `49618661222` e `49619068740`, disparados após alterações do workflow, terminaram sem jobs/logs; o dispatch manual anterior foi negado por HTTP 403 ao token disponível. Isso não comprova que o workflow completo agendou um runner. O próximo agente deve conferir o run/artifact no GitHub e, se o agendamento continuar bloqueado, habilitar Actions para um runner autorizado ou usar runner próprio com espaço suficiente. Não classificar erro de permissão/espaço como falha de compilação.


## Git SHA-256 e checkout do Fire4Nix

O repositório Fire4Nix foi criado com object format Git **SHA-256** (IDs de commit com 64 caracteres). O workflow deve usar `actions/checkout` v6.0.3 ou superior com suporte explícito a SHA-256. Pin atualmente utilizado: `actions/checkout@df4cb1c069e1874edd31b4311f1884172cec0e10` (v6.0.3). A versão v4.2.2 falhou com `mismatched algorithms: client sha1; server sha256` porque inicializou o clone em SHA-1.

O contexto `runner` não pode ser usado no `env` do job. `ROCKNIX_DIR` é definido no primeiro step a partir da variável de ambiente `RUNNER_TEMP` e exportado para os steps seguintes por `GITHUB_ENV`.

O workflow também existe em `main` para habilitar `workflow_dispatch`; o filtro de push continua restrito a `feature/ssh-deploy-rocknix`.

### Estado da execução de recuperação

Run #15 `49621388281`, commit Fire4Nix `69c1394f75f80e883be39d17a30dad333d2ee07b2856de5cb83032386fab3497`: checkout e verificação do SHA imutável passaram. Na última consulta, o job ainda executava a preparação do runner. Nenhum build ou artefato WPE foi confirmado ainda. Acompanhar a execução no GitHub antes de declarar sucesso.
