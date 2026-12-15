# Fire4Nix

Navegador leve para portáteis ROCKNIX/RK3326, executado diretamente por scripts Shell (.sh). Não é um aplicativo Android e não requer APK.

> Estado: protótipo de integração. Ainda não é um navegador validado no R36S/R36H físico.

## Motores de navegação

O modo automático prioriza Chromium, Brave e Firefox quando instalados. Cog/WPE legado só é selecionado por `FIRE4NIX_ENGINE=cog`, `wpe` ou `wpe-mini`; não é a rota padrão. Para WPE moderno, a direção de desenvolvimento é um launcher próprio com WPEPlatform 2.54+, condicionado à confirmação das bibliotecas e do backend gráfico no ROCKNIX instalado. Consulte `docs/WPE-ARM64-RESEARCH.md`.

## Começar

Diagnóstico não destrutivo (inclui GPU/DRM, driver, Wayland, EGL/GLES e Vulkan quando as ferramentas estão disponíveis):

```sh
sh scripts/fire4nix-check.sh
```

Listar motores detectados:

```sh
sh scripts/fire4nix-launch.sh --list
```

Abrir a página inicial:

```sh
sh Fire4Nix.sh
```

Abrir um endereço:

```sh
sh Fire4Nix.sh https://example.org
```

No modo automático, o launcher procura Chromium, Brave e Firefox instalados. Cog/WPE legado só é iniciado quando selecionado explicitamente. Não baixa motores automaticamente. Quando usa Flatpak, concede acesso somente de leitura à pasta Fire4Nix para permitir a abertura do HTML local. Chromium, Brave e Firefox iniciam em modo quiosque por padrão.

## Variáveis úteis

- `FIRE4NIX_ENGINE=auto|cog|wpe|wpe-mini|chromium|brave|firefox`
- `FIRE4NIX_KIOSK=1` (padrão) ativa o modo quiosque; `FIRE4NIX_KIOSK=0` desativa para depuração. Outros valores são recusados.
- `FIRE4NIX_GAMEPAD=0`: não inicia o auxiliar gptokeyb.
- `FIRE4NIX_START_URL=https://example.org`: define a URL inicial.
- `FIRE4NIX_FLATPAK_BIN=/caminho/flatpak`: seleciona o executável Flatpak.
- `FIRE4NIX_GAMEPAD_PROFILE=/caminho/perfil.gptk`: seleciona perfil alternativo.

## Controles e teclado virtual

O perfil `input/fire4nix.gptk` reaproveita o mapeamento lógico SDL do projeto histórico:
- Direcional: navegar; A/Start: Enter; B: Esc; X: Tab; Y: Espaço.
- Analógico esquerdo: ponteiro; R3: clique esquerdo; L3: clique direito.
- L1/R1: Home/End; L2/R2: Page Up/Page Down.
- Select+A: histórico; Select+B: sair; Select+X: recarregar.
- Select+Y: nova aba; Select+L2/R2: aba anterior/próxima.
- Select+L1/R1: voltar/avançar (Alt+Seta esquerda/direita); após abrir um site pela página inicial, Select+L1 retorna pela pilha de histórico.

Na página inicial, abra **Teclado virtual**. O direcional move o foco, A insere a tecla e Escape/B fecha o teclado. Termos de pesquisa simples vão ao DuckDuckGo; endereços reconhecidos recebem HTTPS por padrão. Os favoritos usam o armazenamento local do motor; se ele estiver bloqueado, a página informa que não foi possível salvar ou ler os dados.

## Segurança

- TLS/certificados permanecem habilitados.
- Nenhum `--no-sandbox` é adicionado ao Chromium.
- Nenhum arquivo em /usr é alterado.
- O Flatpak recebe acesso somente de leitura ao diretório do app, não ao host inteiro.
- O wrapper encerra apenas o processo gptokeyb iniciado pela própria sessão.

## Testes

`sh tests/test_launcher.sh` executa smoke tests com Flatpak e gptokeyb simulados. Isso não comprova renderização, GPU, uinput ou funcionamento físico do controle.

Veja `docs/ARCHITECTURE.md`, `docs/ROCKNIX-COMPATIBILITY.md`, `docs/WPE-ARM64-RESEARCH.md`, `docs/INPUT-CONTROLLER-AUDIT.md`, `docs/STATUS-2026-12-14.md` e `docs/STATUS-2026-12-15.md`.

A auditoria estática confirmou a sintaxe principal do perfil gptokeyb contra o código upstream consultado. A sensibilidade do analógico não foi alterada: depende de teste físico no R36S/R36H.

O repositório é uma base nova e seletiva, não uma migração integral do repositório histórico Baltdh/Fire4nix.


## Implantação por SSH no ROCKNIX

Com o clone local limpo e na branch desejada, transfira a versão atual para o portátil:

```sh
sh deploy/fire4nix-deploy-ssh.sh usuario@IP_DO_ROCKNIX
```

O script empacota o commit atual, envia por SCP, valida os scripts no destino e instala em `~/Fire4Nix`. Se já houver uma instalação, ela é preservada em uma pasta de backup. Não usa sudo, não instala pacotes e não inicia o navegador. Consulte [docs/SSH-DEPLOYMENT.md](docs/SSH-DEPLOYMENT.md) para requisitos, diagnóstico e reversão.


## Download direto pela internet no ROCKNIX

Se o repositório estiver temporariamente público, o R36S/R36H pode baixar o instalador diretamente pelo terminal, sem computador, Git, SSH ou token. No ROCKNIX:

```sh
cd /tmp
wget -O fire4nix-install-online.sh https://raw.githubusercontent.com/BaltazarDH/Fire4nix/feature/ssh-deploy-rocknix/deploy/fire4nix-install-online.sh
sh fire4nix-install-online.sh
```

O instalador baixa o arquivo-fonte por HTTPS, valida gzip, caminhos do arquivo e sintaxe dos scripts, preserva a instalação anterior e instala em `~/Fire4Nix`. Não usa sudo, não instala pacotes e não inicia o navegador. Depois do download e da instalação, o repositório pode voltar a ser privado. Consulte [docs/ONLINE-INSTALL-ROCKNIX.md](docs/ONLINE-INSTALL-ROCKNIX.md).