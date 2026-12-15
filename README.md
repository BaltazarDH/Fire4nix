# Fire4Nix

Navegador leve para portáteis ROCKNIX/RK3326, executado diretamente por scripts Shell (.sh). Não é um aplicativo Android e não requer APK.

> Estado: protótipo de integração. Ainda não é um navegador validado no R36S/R36H físico.

## Objetivo da primeira versão

1. Detectar os motores instalados sem presumir que estejam presentes.
2. Priorizar WPE/Cog quando houver runtime compatível; usar Chromium/Brave/Firefox como alternativas.
3. Verificar Wayland e registrar diagnósticos antes de iniciar.
4. Manter interface, motor e controles separados.
5. Integrar os controles do portátil por meio do gptokeyb do ROCKNIX, sem instalar drivers ou alterar o rootfs.
6. Oferecer teclado virtual local para digitação por botões e direcional.

## Começar

Diagnóstico não destrutivo:

```sh
sh scripts/fire4nix-check.sh
```

Listar motores detectados:

```sh
sh scripts/fire4nix-launch.sh --list
```

Abrir a página inicial do Fire4Nix com o ciclo de controle:

```sh
sh Fire4Nix.sh
```

Abrir uma URL:

```sh
sh Fire4Nix.sh https://example.org
```

O launcher direto `scripts/fire4nix-launch.sh` é útil para diagnóstico e testes; para uso normal, prefira `Fire4Nix.sh`, que inicia e encerra o auxiliar de controle junto com a sessão do navegador.

## Controles e teclado virtual

O perfil `input/fire4nix.gptk` reaproveita o mapeamento histórico do projeto para o gptokeyb do ROCKNIX:

- Direcional: navegação por foco.
- A/Start: Enter; B: Esc; X: Tab; Y: Espaço.
- Analógico esquerdo: ponteiro do mouse; R3: clique esquerdo; L3: clique direito.
- L1/R1: Home/End; L2/R2: Page Up/Page Down.
- Select+A: Ctrl+H; Select+B: Ctrl+Q; Select+X: Ctrl+R.
- Select+L1/R1: voltar/avançar.

O mapeamento usa nomes lógicos SDL, não índices físicos presumidos. O auxiliar é opcional e não substitui a validação no aparelho. Para desativá-lo temporariamente:

```sh
FIRE4NIX_GAMEPAD=0 sh Fire4Nix.sh
```

Na página inicial, abra **Teclado virtual**. Use o direcional para mover o foco, A para inserir caracteres e o botão **IR / PESQUISAR** para navegar. O teclado é local à página e não exige teclado físico.

## Motores previstos

- WPE WebKit / Cog (preferencial quando runtime AArch64 completo e compatível estiver disponível).
- Chromium Flatpak: org.chromium.Chromium.
- Brave Flatpak: com.brave.Browser.
- Firefox Flatpak: org.mozilla.firefox.
- Binários nativos, quando presentes.

O launcher não baixa motores automaticamente. A presença de uma receita no código-fonte do ROCKNIX não significa que o pacote esteja instalado na imagem do aparelho.

## Segurança e compatibilidade

- TLS/certificados não são desativados.
- Nenhum `--no-sandbox` é adicionado ao Chromium.
- Nenhum arquivo em /usr é alterado.
- Diagnósticos não coletam histórico, senhas ou conteúdo de navegação.
- O encerramento do auxiliar afeta somente o processo iniciado pela sessão Fire4Nix.
- Não executar como root se não for necessário.

## Testes e documentação

- `sh tests/test_launcher.sh`: smoke test host-side com motores e gamepad simulados.
- docs/ARCHITECTURE.md
- docs/ROCKNIX-COMPATIBILITY.md
- docs/STATUS-2026-12-14.md

Os testes simulados não comprovam renderização, GPU, entrada uinput ou funcionamento físico do controle no R36S/R36H.

## Base histórica

O desenvolvimento aproveita a pesquisa e os módulos do repositório histórico Baltdh/Fire4nix. O código antigo contém experimentos e snapshots que precisam ser auditados antes de serem importados. Não considerar ZIPs antigos como releases prontos.
