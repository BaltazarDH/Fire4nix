# Pesquisa WPE/WebKit e controles no ROCKNIX — 14/12/2026

## Conclusão executiva

WPE WebKit continua sendo a opção de menor peso potencial para uma interface dedicada, mas não há base para integrar Cog como se fosse a arquitetura recomendada para versões atuais do WPE.

A partir do WPE WebKit 2.54, lançado em setembro de 2026, a API WPEPlatform está estável e habilitada por padrão. A documentação oficial recomenda que novos projetos criem um launcher pequeno usando WPEPlatform. Cog é descrito como launcher da API legada, e a própria FAQ informa que não haverá releases estáveis do Cog além da série 0.18.x.

Na árvore `ROCKNIX/distribution` branch `next` consultada nesta data, a busca recursiva não encontrou pacote de WPE WebKit, libwpe, WPEBackend-fdo ou Cog. Portanto, não podemos afirmar que o runtime exista no firmware do R36 ou que seja instalável como addon pronto.

## Arquitetura WPE atual

- WPE WebKit 2.54: WPEPlatform estável e habilitada por padrão.
- Saídas WPEPlatform documentadas: Wayland (requer compositor), DRM/KMS (renderização direta) e headless.
- Para destinos comuns, a documentação do WPE informa que WPEPlatform já inclui as implementações necessárias; libwpe e backend externo não são requisitos do novo modelo.
- Cog permanece útil em instalações legadas, mas é baseado na API anterior ao WPEPlatform.
- Uma futura integração correta deve ser um pequeno launcher nativo C/C++/GLib contra WPEPlatform, com seleção explícita de Wayland ou DRM/KMS conforme o ambiente real do ROCKNIX.

Fontes oficiais:
- https://wpewebkit.org/blog/2026-09-16-wpewebkit-2.54.html
- https://wpewebkit.org/about/faq.html
- https://github.com/Igalia/cog

## Evidência do ROCKNIX

A árvore `next` consultada contém addons Flatpak para Chromium, Brave e Firefox, todos com `PKG_ARCH="aarch64 x86_64"`, dependência `tools.flatpak:0.0.0` e exclusão de `Generic-legacy`. Isso confirma que a distribuição oferece integração declarada para ARM64, não que os addons estejam instalados em todo aparelho.

O pacote Chromium contém um wrapper Kodi que inicia o Flatpak com `--no-sandbox`. Fire4Nix não deve copiar essa opção: nosso launcher chama Flatpak diretamente e preserva o sandbox. Não usar `--no-sandbox` como solução de compatibilidade.

A busca na árvore não encontrou receita WPE/Cog. Essa é uma observação da árvore consultada, não prova de que nenhum usuário possa instalar runtime externo.

## Controle: evidência do gptokeyb ROCKNIX

O pacote upstream `projects/ROCKNIX/packages/apps/rocknix-hotkey/package.mk` declara:
- pacote `rocknix-hotkey`;
- dependências `libevdev SDL2 control-gen`;
- instalação do executável em `/usr/bin/gptokeyb`;
- instalação do perfil padrão em `/usr/config/gptokeyb/default.gptk`.

O perfil de exemplo do próprio ROCKNIX usa `l1_hk`, `r1_hk`, `l2_hk` e `r2_hk` com modificadores `add_alt`, confirmando o mecanismo de hotkey usado pelo perfil Fire4Nix.

A documentação do gptokeyb confirma:
- `-c <arquivo.gptk>` seleciona o perfil;
- `_hk` representa hotkey + botão;
- `add_ctrl`/ `add_shift` são modificadores válidos;
- analógicos podem gerar movimento do mouse.

Isso valida a sintaxe e o caminho do executável em nível de fonte. Ainda não comprova que a versão específica instalada no dispositivo corresponda ao commit consultado nem que o controle físico esteja mapeado como esperado.

## Decisão de engenharia

1. Manter Chromium/Firefox/Brave Flatpak como motores utilizáveis quando instalados e detectados.
2. Manter Cog/WPE legado apenas como opção explícita de compatibilidade; não tratá-lo como alvo de desenvolvimento futuro.
3. Não implementar ainda um launcher WPEPlatform: primeiro precisamos conhecer a versão de ROCKNIX instalada, bibliotecas disponíveis, compositor ativo e se a tela usa Wayland ou DRM/KMS.
4. Manter o perfil gptokeyb atual em teste, mas validar hotkeys e analógicos no dispositivo antes de declarar suporte.
5. Não alterar rootfs nem instalar bibliotecas no sistema do usuário durante a fase de diagnóstico.

## Próxima validação no R36

Coletar:
- `uname -m`;
- `cat /etc/os-release`;
- `command -v gptokeyb` e `gptokeyb -h` (se suportado);
- `flatpak --version` e `flatpak list`;
- `echo "$WAYLAND_DISPLAY" "$XDG_RUNTIME_DIR" "$DISPLAY"`;
- saída completa de `sh scripts/fire4nix-check.sh`.

Não instalar nada nem modificar arquivos do sistema nessa etapa.

## Backend gráfico no R36S/RK3326 — revisão 14/12/2026

A documentação de dispositivo do ROCKNIX especifica Mali-G31 e Sway no R36S. Para esse hardware, a própria wiki lista libmali com OpenGL ES 3.2 e Panfrost com OpenGL 3.1 / OpenGL ES 3.1. Portanto, a trilha de renderização a priorizar para um launcher WebKit/WPE é EGL + OpenGL ES; Vulkan deve ser tratado como capacidade separada e condicional, não como requisito do navegador.

**Backend de apresentação preferencial: Wayland.** Se a sessão ROCKNIX estiver sob Sway e o socket Wayland estiver acessível ao processo Fire4Nix, o launcher WPEPlatform deve ser construído como cliente Wayland. DRM/KMS direto só deve ser considerado em sessão sem compositor e com posse/permissão explícita do dispositivo DRM; tentar abrir KMS enquanto Sway controla a tela pode falhar ou disputar o display.

A matriz oficial de dispositivo é uma indicação de software da distribuição, não prova de que cada imagem/clonado carregue libmali ou Panfrost. O diagnóstico deve revelar: driver do DRM card, nós renderD, EGL vendor/renderer/version e extensões, e disponibilidade real de Vulkan via ICD. eglinfo e vulkaninfo são sondas opcionais; não instalar ferramentas nem alterar permissões para obtê-las.

**Consequência de implementação:** não iniciar um launcher WPEPlatform DRM/KMS ainda. Primeiro executar sh scripts/fire4nix-check.sh e registrar se a sessão está em Wayland/Sway, qual driver está ligado ao DRM e qual EGL renderer aparece. Se Wayland + EGL/GLES estiverem operacionais, avançar com um protótipo WPEPlatform Wayland; caso contrário, avaliar o stack já funcional do Chromium Flatpak antes de adicionar bibliotecas.

Fontes:
- https://rocknix.org/devices/unbranded/game-console-r35s-r36s/
- https://docs.mesa3d.org/drivers/panfrost.html
- https://github.com/ROCKNIX/distribution/releases (release 20261202; changelog menciona correção Vulkan para RK3326)