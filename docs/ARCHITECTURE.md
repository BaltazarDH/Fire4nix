# Arquitetura inicial

## Princípio

Fire4Nix será um shell pequeno. O motor de renderização será uma dependência separada e detectada em tempo de execução. Isso evita distribuir um WebKit/Chromium completo dentro do pacote do launcher.

## Componentes

- `Fire4Nix.sh`: entrypoint para uso normal.
- `scripts/fire4nix-check.sh`: diagnóstico não destrutivo do sistema, sessão gráfica, rede e motores conhecidos.
- `scripts/fire4nix-launch.sh`: seleção explícita ou automática do motor e abertura da URL.
- `scripts/fire4nix-session.sh`: ciclo de vida do auxiliar de controle e do processo do navegador.
- `input/fire4nix.gptk`: perfil de mapeamento lógico SDL para gptokeyb/ROCKNIX.
- `ui/`: interface local 640x480, campo de endereço, favoritos e teclado virtual navegável pelo controle.
- `tests/`: testes host-side com executáveis simulados.

## Ordem de seleção

1. Motor definido em `FIRE4NIX_ENGINE`.
2. Cog/WPE legado somente se instalado e selecionado explicitamente.
3. Chromium Flatpak.
4. Brave Flatpak.
5. Firefox Flatpak.
6. Binários nativos Chromium/Firefox.

WPE WebKit 2.54 mudou a direção recomendada: novos launchers devem usar WPEPlatform, não Cog legado. A árvore ROCKNIX `next` consultada não contém receita de WPE/Cog; a implementação WPEPlatform fica bloqueada até confirmar runtime, bibliotecas e backend gráfico no aparelho. Ver `docs/WPE-ARM64-RESEARCH.md`.

Para o R36S, a documentação ROCKNIX aponta Mali-G31, Sway e caminhos libmali (GLES 3.2) / Panfrost (GL 3.1 e GLES 3.1). A rota de integração a investigar é EGL + OpenGL ES como cliente Wayland; DRM/KMS direto só em sessão sem compositor. Vulkan é sondado separadamente e não é requisito assumido para o navegador. `scripts/fire4nix-check.sh` inventaria driver DRM, nós render, variáveis gráficas e executa sondas EGL/Vulkan quando disponíveis. Ver `docs/ROCKNIX-COMPATIBILITY.md`.

## Acesso ao arquivo inicial e modo tela cheia

O HTML inicial é local. Quando Chromium, Brave ou Firefox rodam dentro do Flatpak, o sandbox precisa ler o diretório do Fire4Nix; o launcher concede somente `--filesystem=<APP_DIR>:ro` para esse diretório. Não concede acesso geral ao host nem desativa o sandbox.

O modo quiosque é padrão para Chromium, Brave e Firefox (`FIRE4NIX_KIOSK=1`). Pode ser desativado para depuração com `FIRE4NIX_KIOSK=0`. O launcher não força flags específicas em Cog/WPE porque as opções variam entre versões e builds.

## Controle do portátil

O perfil gptokeyb foi recuperado do repositório histórico e usa nomes lógicos SDL, não números físicos de botões. O manifesto ROCKNIX `next` consultado instala o binário em `/usr/bin/gptokeyb` e o perfil padrão em `/usr/config/gptokeyb/default.gptk`; a presença no manifesto não garante que a imagem instalada tenha o pacote. O teclado virtual da página inicial permite inserir letras, números e pontuação sem teclado físico. O foco pode ser movido por Tab ou pelas setas do controle; no teclado virtual, as setas escolhem a tecla visível geometricamente mais próxima, respeitando linhas de comprimentos diferentes. Enter/A seleciona a tecla. Escape/B fecha o teclado virtual.

O perfil reserva combinações Select+Y para nova aba, Select+L2/R2 para alternar abas, Select+A para histórico, Select+X para recarregar e Select+L1/R1 para voltar/avançar. Esses atalhos são enviados ao motor do navegador; a disponibilidade visual de abas depende do modo quiosque e do motor instalado.

O wrapper de sessão:

- inicia o auxiliar somente para abertura interativa;
- permite desativação por `FIRE4NIX_GAMEPAD=0`;
- não inicia um segundo auxiliar quando `pgrep` identifica um gptokeyb já ativo;
- aguarda brevemente e detecta encerramento imediato;
- encerra apenas o PID que a própria sessão iniciou;
- ao receber INT/TERM, encerra o processo do navegador iniciado pela sessão e depois o auxiliar gptokeyb.

O teste host-side simula o auxiliar e verifica start/stop. Isso não prova que o firmware exponha o gptokeyb, que o perfil corresponda à revisão do controle, ou que uinput entregue eventos ao compositor.

## Pesquisa e endereços

A página inicial diferencia endereços com domínio/IP de termos de pesquisa simples. Termos simples são enviados ao DuckDuckGo; endereços sem esquema recebem HTTPS. Esquemas diferentes de HTTP, HTTPS e file são recusados pela interface.

## Por que não incorporar o motor

O código ROCKNIX next declara add-ons Chromium e Brave para AArch64 via Flatpak; Chrome está limitado a x86_64 no manifesto consultado. Isso é uma integração de distribuição, não garantia de que esses aplicativos estejam pré-instalados na imagem RK3326. WPE não apareceu como pacote pronto na árvore consultada. Por isso, Fire4Nix precisa detectar recursos reais no aparelho.

## Portões de qualidade

- Não marcar navegador funcional com base apenas em compilação ou seleção do motor.
- Confirmar ELF AArch64, ABI, bibliotecas transitivas e subprocessos do runtime WPE.
- Confirmar socket Wayland real e renderização 640x480.
- Testar HTTP e HTTPS com certificados válidos.
- Testar foco, teclado virtual, gamepad e analógicos no hardware.
- Confirmar encerramento limpo do navegador e do auxiliar.
- Preservar rollback e nunca escrever no rootfs.

## Estado conhecido

A auditoria histórica documenta que a interface SDL antiga continha uma ponte que registrava comandos em journal sem comprovar navegação real. O novo caminho deve evitar tratar retorno de sucesso do bridge como prova de que uma página foi carregada.
