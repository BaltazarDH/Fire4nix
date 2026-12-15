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

## Revisão upstream WPEPlatform e versão estável — 15/12/2026

Consulta refeita à documentação oficial do WPE WebKit em 15/12/2026.

- A página oficial "Get WPE" identifica **WPE WebKit 2.54.5** como versão estável mais recente nesta data; 2.55.1 aparece como desenvolvimento. A recomendação para Fire4Nix passa a ser avaliar 2.54.5, não fixar 2.54.1. Antes de baixar/buildar, registrar URL e SHA-256 do tarball exato.
- Desde 2.54, o WPEPlatform está incluído no próprio WPE WebKit. Para Wayland, DRM/KMS e headless, não são necessários libwpe, WPEBackend-fdo nem Cog (todos pertencem à API legada).
- A FAQ oficial mostra que o launcher mínimo pode ser compilado usando o módulo pkg-config `wpe-webkit-2.0`; para selecionar Wayland explicitamente, usar `WPE_PLATFORM=wayland` ou a API `wpe_display_wayland_new()`. O backend Wayland requer um compositor; o R36H já teve Sway/Wayland e socket confirmados.
- A API WPEPlatform entrega eventos à aplicação por meio do sinal `event` de `WPEView`, incluindo eventos de teclado e outros tipos. A documentação descreve também suporte a telas, keymaps, input methods, gestos, gamepads, clipboard e acessibilidade. Isso abre uma integração mais limpa para os atalhos/controles do Fire4Nix, mas o mapeamento concreto do gamepad ainda precisa ser implementado e testado.
- A documentação de arquitetura informa que WPEPlatform recebe os buffers produzidos pelo processo WebKit e os apresenta pela implementação de plataforma; a aplicação não precisa fazer manualmente a apresentação de cada frame, ao contrário do fluxo legado com WPEBackend-fdo.
- O release 2.54.1 corrigiu especificamente a integração Wayland para libwayland-client 1.25 ou superior. O R36H tem biblioteca cliente Wayland 1.26.0 identificada por SONAME/metadado disponível, portanto satisfaz o requisito mínimo documentado; isso não prova compatibilidade completa nem elimina a necessidade de teste.
- A página de desenvolvedores recomenda meta-webkit/OpenEmbedded/Yocto como conjunto de receitas para builds embarcados. A página "Get WPE" descreve esse caminho como opção simples para cross-compilar WPE e dependências. O ROCKNIX, porém, usa seu próprio sistema de receitas; ainda não foi validado um fluxo de integração direta de meta-webkit nele.

### Decisão técnica revisada

1. Alvo de pesquisa: WPE WebKit 2.54.5 + WPEPlatform Wayland, launcher C/C++ mínimo próprio; não usar Cog/libwpe legado como base nova.
2. Compilar em host Linux ARM64 cross-build/sysroot alinhado ao ROCKNIX, ou adaptar receita ao sistema de build ROCKNIX. Não copiar um pacote Debian/Ubuntu diretamente sem resolver ABI e dependências.
3. Primeiro protótipo deve priorizar navegação HTTPS, teclado/controle e estabilidade; não ativar DRM/KMS direto, Vulkan ou recursos de vídeo acelerado como requisitos iniciais.
4. Não assumir que WPE será leve apenas por ser destinado a embarcados: medir RAM do processo UI, processos WebKit, cache e páginas reais no R36H. A máquina tem cerca de 981 MiB totais, sem swap, com 553 MiB disponíveis na coleta anterior.
5. Nenhum código WPE foi compilado/instalado ainda; nenhuma aceleração WebKit foi validada no aparelho.

Fontes oficiais:
- https://wpewebkit.org/about/get-wpe.html
- https://wpewebkit.org/about/faq.html
- https://wpewebkit.org/about/architecture.html
- https://wpewebkit.org/blog/2026-10-06-wpe-platform.html
- https://wpewebkit.org/release/wpewebkit-2.54.1.html

## Revisão do sistema de build ROCKNIX — pacote individual (15/12/2026)

A documentação oficial de build e de pacotes foi reavaliada. O ROCKNIX não exige necessariamente reconstruir a imagem inteira para testar um pacote: a documentação descreve execução individual de `scripts/build <pacote>` e `scripts/install <pacote>`, com variáveis `PROJECT`, `DEVICE` e `ARCH`. Para RK3326, os valores documentados são `PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64`.

- O sistema de pacotes usa receitas `package.mk`, com `PKG_NAME`, versão, SHA-256, URL, arquitetura, dependências e seleção automática de toolchain conforme CMake/configure/Makefile ou `PKG_TOOLCHAIN`.
- A documentação lista `scripts/build` e `scripts/install` como operações para um pacote individual depois de resolver a receita/dependências.
- A árvore oficial já contém componentes gráficos e multimídia úteis como libepoxy e GStreamer, mas a busca por `wpewebkit` não localizou uma receita WPE. Também não foram localizadas receitas com os nomes pesquisados `libsoup` e `javascriptcore`; isso é resultado da busca textual, não prova de inexistência de dependências com nomes alternativos.
- O build oficial completo de imagem tem requisitos de armazenamento elevados. Para esta investigação, não iniciar `make docker-RK3326` nem `make RK3326`; primeiro estudar uma receita isolada e seu grafo de dependências.
- O caminho mais compatível com o firmware é usar o toolchain/sysroot do próprio ROCKNIX em um host Linux com espaço suficiente, acrescentando uma receita WPE específica para RK3326 e executando somente o build do pacote e dependências necessárias. Depois, extrair o diretório de instalação do pacote e montar um bundle em `/storage/Fire4Nix`. A extração/implantação isolada ainda precisa ser testada; não copiar arquivos diretamente para o rootfs.
- meta-webkit/Yocto continua sendo referência válida de receitas embarcadas, mas passa a ser alternativa secundária. Primeiro avaliar o build system ROCKNIX, pois ele alinha compilador, sysroot, glibc e dependências com o dispositivo real.

**Plano de validação antes de escrever receita:**
1. Obter checkout de ROCKNIX/distribution na mesma linha `next`/release compatível com o firmware 20261201 do R36H.
2. Confirmar a estrutura e os nomes de receitas de dependências necessárias ao WPE 2.54.5 (GTK não é requisito obrigatório do port WPE; Wayland, GLib e bibliotecas de sistema precisam ser verificadas).
3. Criar receita experimental isolada `wpewebkit` com arquitetura `aarch64`, opções WPEPlatform Wayland ligadas e Cog/libwpe legados desligados.
4. Rodar somente `scripts/build wpewebkit` no host. Se dependências não estiverem resolvidas, acrescentá-las de forma explícita e repetir; não iniciar build mundial.
5. Examinar os artefatos em `build.*`/diretório de instalação, dependências ELF e tamanho do bundle; só então preparar pacote portátil de teste para `/storage`.

**Estado:** estratégia de build refinada com base na documentação oficial; nenhum checkout/build/receita foi executado ou criado ainda.

Fontes:
- https://rocknix.org/contribute/build/
- https://rocknix.org/contribute/packages/
- https://github.com/ROCKNIX/distribution/blob/next/Makefile
- https://github.com/ROCKNIX/distribution/blob/next/packages/README.md
