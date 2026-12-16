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

## Auditoria preliminar das dependências WPE no ROCKNIX — 15/12/2026

Foi consultado o arquivo upstream WebKit `Source/cmake/OptionsWPE.cmake` na branch principal, que já identifica versão 2.55.0. **A lista abaixo é uma referência preliminar da série atual, não uma declaração de requisitos exatos do tarball 2.54.5**; antes de escrever a receita, conferir o mesmo arquivo no tag 2.54.5.

### Dependências centrais indicadas pelo CMake WPE atual

- GLib >= 2.70 (componentes GioUnix, Thread e Module).
- HarfBuzz >= 2.7.4, construído com suporte ICU.
- ICU >= 70.1 (data, i18n e uc).
- JPEG, PNG, zlib, SQLite3 e WebP (componente demux).
- libepoxy >= 1.5.4.
- libsoup 3 >= 3.0.
- libxkbcommon >= 0.4.0.
- libxml2 >= 2.9.13.
- Threads.
- Segurança TLS: OpenSSL >= 3.0 se `USE_OPENSSL` for ativado; caso contrário, libgcrypt >= 1.7 e libtasn1.
- DRM/GBM são condicionais às opções `USE_LIBDRM` e `USE_GBM`; não ativar sem necessidade para o alvo Wayland.
- GStreamer e plugins são tratados por opções/checagens próprias; a configuração de mídia deve ser definida explicitamente e não presumida.

### Conferência de receitas ROCKNIX (branch next)

A busca e leitura de receitas confirmaram:
- `libepoxy`: receita em `packages/graphics/libepoxy/package.mk`.
- `harfbuzz`: receita comum existe, mas desabilita ICU; há uma variante `harfbuzz-icu` em `packages/addons/addon-depends/chrome-depends/harfbuzz-icu/package.mk`, que ativa ICU e depende do pacote ICU.
- `libxkbcommon`: receita comum em `packages/wayland/libxkbcommon/package.mk`; habilita Wayland quando `DISPLAYSERVER=wl`.
- `libxml2`: receita em `packages/textproc/libxml2/package.mk`; a receita atual desliga integração ICU e zlib, portanto precisa avaliar se atende o que WebKit espera.
- `libgcrypt`: receita em `packages/security/libgcrypt/package.mk`; depende de `libgpg-error`.
- `sqlite`: receita em `packages/databases/sqlite/package.mk`.
- `libwebp`: receita em `projects/ROCKNIX/packages/graphics/libwebp/package.mk`, específica do projeto ROCKNIX, não na pasta global `packages`.
- GStreamer: receitas existem em `packages/multimedia/gstreamer/` e plugins associados.
- Não foi localizada receita `libsoup`/libsoup3 pela busca na árvore `next`. Isso é um bloqueio provável para WPE upstream, a confirmar por busca de nomes alternativos e submódulos/receitas antes de concluir que está ausente.
- A busca por `wpewebkit` também não encontrou receita existente.

### Consequências

1. WPE não é um executável isolado: o bundle de runtime terá um conjunto considerável de bibliotecas e recursos WebKit, além do launcher.
2. A presença de GLib, ICU, HarfBuzz, epoxy, xkbcommon, libxml2, SQLite e libgcrypt em receitas ROCKNIX não significa que todas as versões/opções atuais satisfaçam WPE 2.54.5.
3. A receita `harfbuzz` comum desliga ICU; a variante `harfbuzz-icu` é candidata, mas precisa confirmar se seus artefatos e nomes de pacote são adequados para dependência de WPE.
4. A ausência aparente de libsoup3 pode exigir adicionar receita e dependências de libsoup 3, ou ajustar uma opção suportada pelo WebKit sem remover recursos essenciais. Não inventar fallback: verificar o CMake do tag 2.54.5.
5. Não desabilitar sandbox, TLS ou processos separados para reduzir dependências sem uma avaliação de segurança explícita.
6. Não ativar DRM/GBM no primeiro protótipo: o dispositivo usa Sway/Wayland e já demonstrou renderização GLES via Wayland. Preferir WPEPlatform Wayland.

**Estado:** auditoria estática de receitas upstream; nenhuma compilação nem alteração na árvore ROCKNIX foi feita.

Referência do código CMake consultado (branch principal, versão indicada no arquivo 2.55.0): https://github.com/WebKit/WebKit/blob/main/Source/cmake/OptionsWPE.cmake

## Dependências e opções verificadas no tag exato WPE 2.54.5 — 15/12/2026

A leitura foi repetida diretamente no arquivo `Source/cmake/OptionsWPE.cmake` do tag `wpewebkit-2.54.5`, não mais apenas na branch principal. O arquivo declara explicitamente `SET_PROJECT_VERSION(2 54 5)`.

### Dependências obrigatórias no CMake desse tag

- GLib >= 2.70.0 (GioUnix, Thread, Module).
- HarfBuzz >= 2.7.4 com componente ICU; ICU >= 70.1 (data, i18n, uc).
- JPEG, PNG, zlib, SQLite3, WebP com demux.
- libepoxy >= 1.5.4.
- libgcrypt >= 1.7.0 e libtasn1.
- libsoup3 >= 3.0.0.
- libxkbcommon >= 0.4.0.
- libxml2 >= 2.9.13.
- Threads.
- FreeType >= 2.9.0.
- Dependências adicionais ativadas por opções padrão: ATK/ATK Bridge, Flite (síntese de voz), libavif, LCMS2, libjxl, libhyphen, WOFF2 ou suporte equivalente no FreeType, libxslt, libsystemd/libelogind para journald, Enchant para correção ortográfica, GI e gi-docgen para introspecção/documentação, e bibliotecas do pipeline GStreamer conforme configuração.

### Opções relevantes no tag 2.54.5

O CMake define WPEPlatform, Wayland, DRM, headless e API legada como habilitados por padrão; também ativa várias funcionalidades opcionais que aumentam o grafo de dependências. Para o primeiro protótipo Fire4Nix, a configuração deve ser explícita:

- Manter `PORT=WPE`, `ENABLE_WPE_PLATFORM=ON`, `ENABLE_WPE_PLATFORM_WAYLAND=ON`.
- Desligar `ENABLE_WPE_LEGACY_API`, `ENABLE_WPE_QT_API` e `ENABLE_COG`; não construir a pilha antiga.
- Desligar `ENABLE_WPE_PLATFORM_DRM` e headless se não forem necessários. O alvo de tela é Wayland/Sway.
- Desligar documentação e introspecção (`ENABLE_DOCUMENTATION`, `ENABLE_INTROSPECTION`) para evitar ferramentas de documentação/gi-docgen no target.
- Avaliar desligar speech synthesis/Flite, spellcheck/Enchant, journald, XSLT, AVIF, JPEG XL, LCMS, WOFF2 externo e outras funções opcionais que não sejam necessárias ao navegador. Cada opção precisa ser confirmada no CMake e no comportamento desejado; não desligar indiscriminadamente recursos web essenciais.
- Não desligar TLS, sandbox ou processos de conteúdo como atalho de build.
- `ENABLE_GAMEPAD` está ON por padrão; Manette >= 0.2.4 é opcional para suporte a gamepad no WebKit. Avaliar receita Manette no ROCKNIX antes de decidir se a API Gamepad do navegador será suportada no primeiro pacote.
- `ENABLE_GPU_PROCESS` depende de `USE_GBM`, e `USE_GBM` depende de `USE_LIBDRM`. A plataforma DRM e o uso de GBM são opções diferentes: não concluir que desligar DRM também elimina GBM/GPU process. O dispositivo já tem libgbm/libdrm no runtime; a configuração final precisa ser testada com o driver Mali e Wayland.
- Wayland requer Wayland >= 1.20 e wayland-protocols >= 1.24. O runtime do R36H tem libwayland-client série 1.26.0; a versão de wayland-protocols no build tree ainda precisa ser conferida.

### Bloqueadores e riscos confirmados

- `libsoup3` é dependência obrigatória no tag 2.54.5. Não foi localizada receita correspondente na árvore ROCKNIX `next` durante a busca. Tratar como bloqueador de receita até localizar alternativa/receita correta.
- A variante HarfBuzz comum do ROCKNIX desliga ICU; WPE requer HarfBuzz com ICU. A variante `harfbuzz-icu` existente é candidata, mas precisa ser verificada quanto a headers, bibliotecas e metadados no sysroot.
- A receita libxml2 atual desliga ICU e zlib; avaliar se isso é compatível com a detecção de dependências do WPE.
- A receita libwebp encontrada está sob `projects/ROCKNIX`; confirmar que é incluída no build RK3326.
- A versão de wayland-protocols e receitas de ATK/ATK Bridge, Flite, AVIF, LCMS, JPEG XL, Hyphen, WOFF2, XSLT, Enchant, GI/gi-docgen, Manette e libsoup precisam ser auditadas antes de fechar a configuração mínima.

**Estado:** lista obrigatória e opções foram confirmadas no tag 2.54.5; matriz de receitas ROCKNIX ainda é parcial. Nenhuma receita ou build foi iniciado.

Fonte exata: https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/cmake/OptionsWPE.cmake

## Investigação do bloqueio libsoup3 e dependências de rede — 15/12/2026

Nova busca na árvore `ROCKNIX/distribution`, branch `next`, e conferência com o CMake exato do WPE 2.54.5.

### Resultado da busca de receitas

Não foram encontrados arquivos de receita correspondentes a:
- `libsoup` / `libsoup3`
- `glib-networking`
- `libmanette` / `manette`

Foram encontrados:
- `libpsl`: não há receita independente óbvia; aparece como dependência/integração em receitas de curl e NetworkManager.
- `nghttp2`: receita em `packages/web/nghttp2/package.mk`.
- `libxml2`: receita em `packages/textproc/libxml2/package.mk`.
- `sqlite`: receita em `packages/databases/sqlite/package.mk`.
- `libtasn1`: não há receita independente localizada; aparece como dependência de GnuTLS.
- `wayland-protocols`: receita em `packages/wayland/wayland-protocols/package.mk`.
- `libepoxy`: receitas global e específica de projeto.
- `at-spi2-core` e `at-spi2-atk`: receitas específicas do projeto ROCKNIX; ATK aparece também nas dependências Chrome.

A busca é por nomes/arquivos na árvore e não exclui que algum componente esteja embutido em outra receita, venha de submódulo ou tenha nome diferente. Ainda assim, libsoup3 e glib-networking são lacunas concretas a resolver.

### Grafo mínimo libsoup3

A documentação de build consultada para libsoup 3.x indica dependências de runtime/build centrais:
- GLib/GObject/GIO.
- glib-networking para TLS e módulos de backend de rede.
- libpsl (Public Suffix List).
- nghttp2 (HTTP/2).
- libxml2.
- SQLite (dependendo da versão/configuração; versões recentes podem tornar essa dependência opcional ou substituí-la por fallback).
- Brotli, sysprof, GObject Introspection, Vala, Kerberos e ferramentas de teste são opcionais em configurações comuns; não incluir sem necessidade.

A lista exata deve ser alinhada à versão libsoup escolhida e ao CMake do WebKit, não copiar cegamente uma receita de outra distribuição.

### Decisão provisória de empacotamento

1. Não tentar compilar WPE antes de resolver libsoup3 e glib-networking.
2. Avaliar adicionar receitas ROCKNIX próprias para libsoup3 e glib-networking, reutilizando nghttp2/libxml2/SQLite e libpsl onde as receitas existentes realmente exportem headers/metadata de desenvolvimento.
3. Não assumir que `libpsl` incluída em curl ou NetworkManager gera pacote reutilizável: verificar se instala `libpsl.so`, headers e `libpsl.pc` no sysroot.
4. Não exigir Manette inicialmente: no WPE, Manette é opcional para suporte gamepad nativo; o Fire4Nix pode inicialmente receber gamepad por sua própria camada de entrada e encaminhar eventos para WPEPlatform. Isso precisa ser validado com a API WPE.
5. Avaliar reduzir funcionalidades WPE opcionais, mas preservar TLS/HTTPS, processos WebKit, sandbox e segurança de conteúdo.
6. A API de browser será um launcher Fire4Nix próprio; não incluir Cog, que pertence à API legada.

**Estado:** bloqueador libsoup3/glib-networking reforçado por busca em nomes de receitas; nenhuma receita foi criada, nenhum build foi executado.

Fontes:
- https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/cmake/OptionsWPE.cmake
- https://wpewebkit.org/release/wpewebkit-2.54.5.html
- https://www.linuxfromscratch.org/blfs/view/git/basicnet/libsoup3.html
- https://github.com/ROCKNIX/distribution/tree/next/packages/web
- https://github.com/ROCKNIX/distribution/tree/next/packages/wayland

## Verificação das receitas existentes e rota TLS — 15/12/2026

Leitura dos arquivos reais de receita na branch ROCKNIX/distribution:next.

### Componentes que podem ser reaproveitados (com ressalvas)

- nghttp2 1.70.0: receita existente, compila biblioteca compartilhada, mas post_makeinstall_target remove /usr/share. Precisa confirmar que headers e libnghttp2.pc são instalados no sysroot para libsoup.
- SQLite 3.53.4: receita existente, habilita biblioteca compartilhada e instala no sysroot. A URL é versionada para 2026.
- libxml2 2.15.3: receita existente, biblioteca compartilhada e headers; desliga ICU e zlib. Isso não impede necessariamente libsoup, mas precisa validar libxml-2.0.pc e linkagem no sysroot.
- libxslt 1.1.45: receita existente; dependência opcional WPE controlada por ENABLE_XSLT.
- wayland-protocols 1.49: receita existente; versão excede o mínimo WPE 1.24.
- libepoxy 1.5.10: receita existente; satisfaz o mínimo WPE 1.5.4.
- ATK 2.38.0 e at-spi2-core 2.61.1: receitas existem, mas a receita at-spi2-core do projeto desliga introspecção e docs e tem ajustes de X11/Wayland. É possível manter ATK desativado no primeiro build se o CMake permitir USE_ATK=OFF; confirmar se isso é aceitável para os requisitos de acessibilidade do produto.
- OpenSSL 3.6.3: existe receita e versão atende o mínimo 3.0 caso o build use OpenSSL. Contudo, no arquivo OptionsWPE.cmake do tag 2.54.5 lido anteriormente, LibGcrypt e Tasn1 aparecem como dependências obrigatórias no bloco inicial; não assumir que ativar OpenSSL elimina essas dependências nesse tag sem revalidar a condição no CMake e no código de configuração.

### Bloqueios de rede mais específicos

- A receita curl explicitamente configura CURL_USE_LIBPSL=OFF; não é evidência de que libpsl seja construída/instalada. Busca não encontrou receita independente de libpsl.
- GnuTLS 3.8.13 usa --with-included-libtasn1, ou seja, embute libtasn1 em sua própria build e não garante libtasn1.so, headers ou libtasn1.pc no sysroot. WPE pede find_package(Tasn1 REQUIRED); uma receita própria ou outra origem de libtasn1 pode ser necessária.
- GnuTLS não substitui automaticamente glib-networking: este último fornece módulos TLS para GIO, e não foi localizada receita independente.
- nghttp2 é reaproveitável apenas depois de verificar artefatos de desenvolvimento; não basta a receita existir.
- A ausência de Manette não bloqueia a compilação básica se a detecção opcional falhar; porém, o Gamepad API do navegador poderá ficar sem backend de gamepad. Fire4Nix deve manter seu próprio roteamento de controles como caminho primário.

### Conclusão da arquitetura de dependências

O caminho não é um bundle WPE pequeno de um único arquivo. O conjunto mínimo ainda exige criar/portar receitas para libsoup3, glib-networking e libpsl (e possivelmente libtasn1), ou comprovar que já estão disponíveis no sysroot com os módulos e metadados corretos. Não desligar TLS nem contornar a detecção de dependências.

**Próxima tarefa técnica:** comparar versões mínimas do CMake 2.54.5 com as receitas ROCKNIX e montar tabela de compatibilidade de headers, .pc, .so e dependências transitivas; depois criar receitas faltantes em branch de desenvolvimento do checkout ROCKNIX no host, não no dispositivo.

Estado: inspeção estática de receitas concluída; nenhuma compilação executada.

Fontes:
- https://github.com/ROCKNIX/distribution/blob/next/packages/web/nghttp2/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/web/curl/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/security/gnutls/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/security/openssl/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/textproc/libxml2/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/databases/sqlite/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/wayland/wayland-protocols/package.mk

## Artefato oficial WPE 2.54.5 fixado — 15/12/2026

Release oficial publicado em 14/12/2026:
- Arquivo: wpewebkit-2.54.5.tar.xz
- Tamanho: 47,3 MiB
- SHA-256 oficial: f9b8bad19d2873a5a433b2d69877319ad1d910cb10fce7d35e2ae8ac42f6f77c
- Página oficial: https://wpewebkit.org/release/wpewebkit-2.54.5.html

Antes de qualquer build, o download no host deve ser validado com esse SHA-256. O tarball tem apenas o código-fonte WPE; não inclui dependências binárias nem garante que o pacote final caiba na RAM/storage do R36H. O checksum deve ser usado para verificar integridade, não como prova de compatibilidade.

## Correção de dependências criptográficas e auditoria de receitas ROCKNIX — 15/12/2026

A leitura direta do arquivo `Source/cmake/OptionsWPE.cmake` no tag imutável `wpewebkit-2.54.5` foi repetida para eliminar a ambiguidade introduzida por comparar com a branch principal mais recente do WebKit.

### Resultado confirmado no tag 2.54.5

- O CMake contém `find_package(LibGcrypt 1.7.0 REQUIRED)`.
- O CMake contém `find_package(Tasn1 REQUIRED)`.
- O CMake contém `find_package(Soup3 3.0.0 REQUIRED)`.
- Nesse arquivo do tag 2.54.5, não existe a opção `USE_OPENSSL` nem a chamada `find_package(OpenSSL)` que aparece em código mais recente. Portanto, não transportar para 2.54.5 a configuração OpenSSL observada na branch principal atual. Para esta versão escolhida, libgcrypt e libtasn1 são dependências obrigatórias explícitas.
- Isso corrige qualquer anotação anterior que sugerisse que OpenSSL 3.x poderia substituir libgcrypt/libtasn1 no WPE 2.54.5.

### Receitas ROCKNIX realmente lidas na branch next

- `packages/security/libgcrypt/package.mk`: libgcrypt 1.12.2, depende de `libgpg-error`; a receita compila e instala a biblioteca e copia `libgcrypt-config` para o sysroot. O arquivo não demonstra sozinho se todos os metadados/headers necessários ao CMake FindLibGcrypt estão exportados; verificar os artefatos após build.
- `packages/security/libgpg-error/package.mk`: libgpg-error 1.61; configura biblioteca estática e remove binários/share da instalação final. A receita é dependência de build do libgcrypt, mas confirmar se o sysroot mantém os headers e a biblioteca estática exigidos.
- `packages/security/gnutls/package.mk`: usa `--with-included-libtasn1`. Isso não fornece, por si só, um pacote independente libtasn1 com headers e metadados para o `find_package(Tasn1 REQUIRED)` do WebKit. Tratar libtasn1 como bloqueador até existir receita standalone ou prova de outra instalação de desenvolvimento compatível.
- `packages/web/nghttp2/package.mk`: nghttp2 1.70.0, habilita biblioteca compartilhada e desabilita docs; precisa validar headers e `libnghttp2.pc` no sysroot.
- `packages/textproc/libxml2/package.mk`: libxml2 2.15.3, biblioteca compartilhada; desliga ICU e zlib. Confirmar `libxml-2.0.pc`, headers e linkagem antes de reutilizar em libsoup3/WPE.

### Resultado da busca por componentes de rede

A busca de código na branch `next` não encontrou receitas com os nomes `libsoup3` ou `glib-networking`. Para `libpsl`, os resultados encontrados apenas mostram:
- curl configurado com `CURL_USE_LIBPSL=OFF`;
- NetworkManager configurado com `libpsl=false`.

Esses resultados não comprovam a existência de biblioteca libpsl reutilizável. A receita libsoup3 ainda precisa ser criada/portada, assim como glib-networking e libpsl, salvo se a auditoria posterior do sysroot encontrar artefatos já instalados.

### Próximas ações técnicas

1. Criar uma matriz por dependência com quatro verificações separadas: receita ROCKNIX, header no sysroot, arquivo `.pc`/config CMake e biblioteca/linkagem AArch64.
2. Obter ou escrever receitas independentes para libtasn1, libpsl, glib-networking e libsoup3, respeitando as versões e dependências da versão escolhida.
3. Confirmar se `libgcrypt-config` é suficiente para o módulo FindLibGcrypt usado pelo WebKit ou se também será necessário gerar/instalar `libgcrypt.pc`.
4. Não começar a compilação integral do WebKit enquanto o grafo de dependências não fechar no sysroot ROCKNIX.
5. Manter TLS/HTTPS e sandbox; não remover dependências criptográficas para forçar a configuração.

**Estado:** leitura estática confirmada; nenhuma receita nova criada; nenhum build iniciado; nenhum arquivo do R36H alterado.

Fontes:
- https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/cmake/OptionsWPE.cmake
- https://github.com/ROCKNIX/distribution/blob/next/packages/security/libgcrypt/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/security/libgpg-error/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/security/gnutls/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/web/nghttp2/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/textproc/libxml2/package.mk
- https://www.linuxfromscratch.org/blfs/view/git/basicnet/libsoup3.html

## Como o CMake do WebKit localiza LibGcrypt, Tasn1 e Soup3 — 15/12/2026

Foram lidos os módulos auxiliares do próprio tag `wpewebkit-2.54.5`, não apenas as chamadas `find_package` em `OptionsWPE.cmake`.

### FindLibGcrypt.cmake

O módulo:
- tenta primeiro pkg-config para `libgcrypt` e `gpg-error`;
- procura também o executável `libgcrypt-config` como fallback;
- exige `gcrypt.h`, uma biblioteca `libgcrypt`, `gpg-error.h` e uma biblioteca `libgpg-error`;
- cria targets CMake separados e vincula GpgError como dependência de LibGcrypt.

Consequência para ROCKNIX: a receita existente libgcrypt 1.12.2 copia `libgcrypt-config` para o sysroot, o que é um ponto positivo. A receita libgpg-error 1.61 configura biblioteca estática e remove binários/share da instalação final; isso não a desqualifica automaticamente, pois o FindLibGcrypt usa `find_library` e pode localizar uma biblioteca estática, mas é obrigatório confirmar que o sysroot contém `gpg-error.h` e `libgpg-error.a` (ou equivalente utilizável). O script `libgcrypt-config` sozinho não substitui esses dois artefatos.

### FindTasn1.cmake

O módulo tenta pkg-config `libtasn1`, depois procura diretamente uma biblioteca chamada `tasn1`. O requisito final é a biblioteca; o caminho manual também procura `libtasn1.h` para incluir diretórios, mas o teste obrigatório do FindPackageHandleStandardArgs é a variável da biblioteca. O build ROCKNIX de GnuTLS com `--with-included-libtasn1` não garante uma biblioteca independente `libtasn1` no sysroot. A receita standalone continua necessária, salvo se uma biblioteca independente já existir.

### FindSoup3.cmake

O módulo consulta pkg-config `libsoup-3.0`, procura biblioteca `soup-3.0` e cabeçalho `libsoup/soup.h`; se pkg-config não fornecer versão, tenta ler `soup-version.h`. Logo, a receita libsoup3 precisa instalar a biblioteca compartilhada, headers públicos e preferencialmente `libsoup-3.0.pc` no sysroot AArch64. A ausência de um arquivo .pc não é isoladamente fatal se a biblioteca e o header permitirem detectar o pacote, mas sem ambos o CMake falhará.

### Critérios de aceitação do grafo de dependências

Para fechar o bloqueio sem tentativa-e-erro cega, a auditoria do sysroot deve conferir:
- LibGcrypt: `gcrypt.h`, biblioteca libgcrypt, `gpg-error.h`, biblioteca libgpg-error e `libgcrypt-config` ou ambos os .pc.
- Tasn1: biblioteca libtasn1; idealmente também `libtasn1.h` e `libtasn1.pc`.
- Soup3: `libsoup/soup.h`, biblioteca libsoup-3.0 e `libsoup-3.0.pc` com versão >=3.0.
- Nghttp2: header público, biblioteca e metadados que a receita libsoup escolhida espera.
- Libxml2: header, biblioteca e `libxml-2.0.pc`.
- Todos os artefatos precisam ser da arquitetura AArch64 e pertencer ao mesmo sysroot/toolchain ROCKNIX.

**Estado:** módulos Find do WebKit inspecionados; ainda não foi compilado o sysroot, nem foram criadas receitas novas ou executados builds.

Fontes exatas:
- https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/cmake/FindLibGcrypt.cmake
- https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/cmake/FindTasn1.cmake
- https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/cmake/FindSoup3.cmake
- https://github.com/ROCKNIX/distribution/blob/next/packages/security/libgcrypt/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/security/libgpg-error/package.mk

## Fechamento parcial do grafo libsoup3/TLS — candidatos de versões e configuração enxuta — 15/12/2026

Foram lidos os arquivos Meson upstream de libsoup 3.8.2, glib-networking 2.90.1 e libpsl 0.23.3, além das versões correspondentes encontradas nas fontes de release e receitas ROCKNIX.

### Versões candidatas compatíveis

| Componente | Versão candidata | Evidência/compatibilidade |
|---|---:|---|
| libsoup | 3.8.2 | Release GNOME de 13/12/2026; WPE 2.54.5 pede Soup3 >=3.0.0. SHA-256 oficial: `9e15633566bf262f052a7cd5b873538df83477b966ac5c7ca9705b2d0bad9570`. |
| glib-networking | 2.90.1 | Release GNOME de 23/10/2026; requer GLib >=2.73.3 e GnuTLS >=3.7.4 quando o backend GnuTLS está habilitado. SHA-256 oficial: `ea95636590098355a05e3027579dba1a9a950b05e456b2488ea03d82e4b6c18a`. |
| libpsl | 0.23.3 | Release upstream de agosto de 2026; libsoup pede libpsl >=0.20. Pode usar ICU como backend IDNA. Não fixar SHA-256 ainda: validar o arquivo oficial de release e sua assinatura/checksum no host. |
| libtasn1 | 4.21.0 | Release GNU de janeiro de 2026; necessário ao FindTasn1 do WPE. SHA-256 oficial publicado em Base64; converter/verificar diretamente com o arquivo no host antes de gravar em receita. |

### Compatibilidade observada com receitas ROCKNIX

- GLib 2.89.3 na receita `packages/devel/glib/package.mk`: atende libsoup (>=2.70), glib-networking (>=2.73.3) e WPE (>=2.70).
- GnuTLS 3.8.13 na receita ROCKNIX: atende glib-networking (>=3.7.4).
- ICU 78.3 na receita `packages/addons/addon-depends/icu/package.mk`: pode ser selecionada como backend de IDNA do libpsl, evitando introduzir libunistring como nova dependência. A receita precisa ser confirmada como disponível no alvo ROCKNIX principal e no sysroot ARM64.
- libidn2 2.3.8 existe, mas a busca não localizou libunistring. Para reduzir o grafo, a configuração candidata do libpsl é `-Druntime=libicu`, usando o ICU já requerido pelo WebKit.
- nghttp2 1.70.0 existe; libsoup 3.8.2 exige libnghttp2 e detecta a API nova a partir de >=1.50. Confirmar headers e metadados no sysroot.
- SQLite e zlib têm receitas existentes; confirmar artefatos no sysroot.
- Não foram localizadas receitas ROCKNIX para libsoup, glib-networking ou libpsl.

### Opções Meson candidatas (ainda não testadas no cross-build)

**glib-networking 2.90.1**
- Habilitar backend GnuTLS (`-Dgnutls=enabled`); GnuTLS é obrigatório como ao menos um backend TLS.
- Desabilitar integrações não essenciais sem receitas confirmadas: `-Dlibproxy=disabled -Dgnome_proxy=disabled`.
- Desabilitar testes para pacote cross-compilado: `-Dtests=false -Dinstalled_tests=false`.
- O pacote instala módulos GIO; a implantação isolada deverá garantir que o processo Fire4Nix consiga carregá-los, provavelmente por `GIO_EXTRA_MODULES` apontando para o diretório do bundle. Validar com HTTPS real; não basta compilar a biblioteca.

**libpsl 0.23.3**
- Selecionar `-Druntime=libicu` para usar ICU 78.3 e não depender de libunistring/libidn2.
- Desativar documentação/testes no pacote: `-Ddocs=false -Dtests=false`.
- Preservar dados PSL embutidos (`builtin=true`) para evitar dependência de arquivo de dados externo em runtime, sujeito à validação do build.
- Confirmar se a configuração selecionada gera `libpsl.so`, headers e `libpsl.pc`.

**libsoup 3.8.2**
- Requer GLib >=2.70, libnghttp2, libpsl >=0.20, SQLite e zlib.
- Brotli >=1.1.0 e Zstd são opções; podem ser desativadas inicialmente para reduzir dependências, sem desligar HTTPS.
- Sysprof, introspecção, Vala, documentação, testes e GSSAPI/NTLM são opcionais e devem ficar desabilitados se não forem necessários.
- `tls_check=true` testa se GIO tem TLS funcional durante a configuração. Em cross-build esse teste pode falhar por não carregar módulos GIO do sysroot no host. Pode-se usar `-Dtls_check=false` somente como workaround de configuração, **desde que** glib-networking seja empacotado e carregado no runtime. Isso não pode ser interpretado como autorização para entregar navegador sem TLS.
- A versão 3.8.2 é maior que o mínimo do WPE e contém a API de compressão introduzida em libsoup 3.7.3.

### Próximo bloqueio

Antes de escrever as receitas definitivas, verificar no checkout ROCKNIX se ICU 78.3, GnuTLS 3.8.13, SQLite, zlib e nghttp2 realmente instalam headers/libs/metadata no sysroot do projeto RK3326. Depois disso, as quatro receitas ausentes podem ser preparadas e compiladas em sequência: libtasn1, libpsl, glib-networking, libsoup. A ordem final deve respeitar as dependências de cada receita.

**Estado:** versões candidatas e opções identificadas; nenhuma receita foi criada; nenhum cross-build executado; nenhum arquivo do dispositivo alterado.

Fontes:
- https://download.gnome.org/sources/libsoup/3.8/
- https://download.gnome.org/sources/glib-networking/2.90/
- https://github.com/rockdaboot/libpsl/releases
- https://ftp.gnu.org/gnu/libtasn1/
- https://github.com/GNOME/libsoup/blob/3.8.2/meson.build
- https://github.com/GNOME/libsoup/blob/3.8.2/meson_options.txt
- https://github.com/GNOME/glib-networking/blob/2.90.1/meson.build
- https://github.com/GNOME/glib-networking/blob/2.90.1/meson_options.txt
- https://github.com/rockdaboot/libpsl/blob/0.23.3/meson_options.txt
- https://github.com/ROCKNIX/distribution/tree/next/packages

## Auditoria do mecanismo real de build ROCKNIX e sysroot ARM64 — 15/12/2026

Foi lido o código da branch `next` do ROCKNIX, especialmente `scripts/build` e `config/functions`, além das receitas reais do conjunto de dependências.

### Como o ROCKNIX faz cross-build (confirmado no código)

- `scripts/build <package>[:target|host|init|bootstrap]` é o ponto de entrada de build por pacote. O alvo padrão é `target`.
- O script lê `PKG_DEPENDS_TARGET` e, em build sequencial, chama `scripts/build` recursivamente para cada dependência antes de compilar o pacote.
- O resolvedor de pacotes indexa `packages/`, `projects/ROCKNIX/packages/` e `projects/ROCKNIX/devices/<DEVICE>/packages/`; se houver uma receita local/projeto e uma global com o mesmo nome, o mecanismo prefere a receita local, mas falha se encontrar duplicidade dentro do mesmo nível de resolução.
- O Meson cross-file é gerado pelo próprio ROCKNIX: define compilador C/C++, linker, archiver, strip, pkg-config, host_machine, sysroot e pkg_config_libdir.
- Para builds target, `PKG_CONFIG_LIBDIR` aponta para `$SYSROOT_PREFIX/usr/lib/pkgconfig:$SYSROOT_PREFIX/usr/share/pkgconfig` e `PKG_CONFIG_SYSROOT_DIR` aponta para o sysroot do build. Isso evita consultar acidentalmente as bibliotecas do host, desde que as receitas instalem os arquivos de desenvolvimento corretamente.
- A configuração Meson também injeta o caminho do `libgcrypt-config` no sysroot, compatível com o fallback de `FindLibGcrypt.cmake` do WebKit.
- O alvo RK3326 é AArch64 no firmware investigado; o script usa `/usr/lib` para a arquitetura aarch64 (usa `/usr/lib32` somente quando ARCH=arm).
- O diretório de instalação temporário por pacote fica em `$BUILD/install_pkg/<nome>-<versão>`; o sysroot compartilhado é separado desse diretório.

### Receitas reabertas e verificadas

| Pacote | Receita ROCKNIX | Versão | Resultado da inspeção |
|---|---|---:|---|
| GLib | `packages/devel/glib/package.mk` | 2.89.3 | shared target; remove ferramentas e dados da instalação final, mas a etapa de build usa sysroot. Atende mínimos GLib do WPE/libsoup/glib-networking. |
| GnuTLS | `packages/security/gnutls/package.mk` | 3.8.13 | atende >=3.7.4 do glib-networking; configura `--with-included-libtasn1` e `--with-included-unistring`, portanto não gera garantia de bibliotecas standalone para o WPE/libpsl. |
| ICU | `packages/addons/addon-depends/icu/package.mk` | 78.3 | receita existente; depende de ICU host para cross-build e tem `PKG_BUILD_FLAGS=-sysroot`. Precisa validar artefatos AArch64/headers/pkg-config no sysroot antes de escolher libpsl com ICU. |
| libidn2 | `packages/textproc/libidn2/package.mk` | 2.3.8 | shared habilitado, static desabilitado. Alternativa para libpsl, mas depende de libunistring; GnuTLS embute unistring e não fornece necessariamente libunistring standalone. |
| nghttp2 | `packages/web/nghttp2/package.mk` | 1.70.0 | shared library only; remove `/usr/share` da instalação final. Atende o teste de API >=1.50 em libsoup 3.8.2, mas headers e .pc ainda precisam ser validados no sysroot. |
| libxml2 | `packages/textproc/libxml2/package.mk` | 2.15.3 | shared; desliga ICU, zlib, iconv e testes. Supera o mínimo >=2.9.13 do WPE. É requisito do WPE; não foi confirmado como requisito direto de compilação do libsoup 3.8.2. |
| SQLite | `packages/databases/sqlite/package.mk` | 3.53.4 | shared habilitado, static desabilitado; libsoup 3.8.2 usa sqlite3 com fallback por biblioteca/header. |
| libgcrypt | `packages/security/libgcrypt/package.mk` | 1.12.2 | depende de libgpg-error; instala `libgcrypt-config` no sysroot e a receita é reconhecida pelo cross-file Meson. |
| libgpg-error | `packages/security/libgpg-error/package.mk` | 1.61 | static-only; não remove explicitamente headers/libs do sysroot. Compatibilidade deve ser verificada após build: `gpg-error.h` e `libgpg-error.a`. |

### Ajustes na escolha de libsoup

A inspeção direta de `GNOME/libsoup` tag 3.8.2 mostra:
- GLib >=2.70;
- nghttp2 é dependência e a API recente é reconhecida com versão >=1.50;
- SQLite é dependência;
- libpsl >=0.20;
- Brotli >=1.1.0 e Zstd >=1.4.0 são opcionais por feature;
- zlib tem detecção/fallback;
- `tls_check` é habilitado por padrão e verifica TLS real no backend GIO.
A página BLFS consultada para libsoup 3.8.1 recomenda versões de dependências mais novas do que as receitas ROCKNIX existentes, mas isso não significa automaticamente que o código Meson de 3.8.2 imponha esses mínimos. O arquivo upstream 3.8.2 é a fonte de verdade para suas verificações; a compilação ainda precisa provar compatibilidade.
Correção de escopo: libxml2 é requisito explícito do WPE WebKit 2.54.5; a leitura do Meson libsoup 3.8.2 não encontrou uma dependência obrigatória direta de libxml2.

### Estratégia de pacote proposta

1. Reutilizar receitas ROCKNIX já existentes para GLib, GnuTLS, SQLite, nghttp2, libxml2, libgcrypt e libgpg-error.
2. Construir uma receita standalone `libtasn1` para o detector `FindTasn1.cmake` do WPE.
3. Construir `libpsl` com ICU somente depois de validar ICU target; se ICU não estiver completo no sysroot, escolher libidn2 somente se a dependência standalone libunistring estiver resolvida.
4. Construir `glib-networking` com GnuTLS habilitado e integrações libproxy/GNOME desabilitadas inicialmente. Confirmar o caminho de instalação dos módulos GIO e preparar variável de runtime `GIO_EXTRA_MODULES` no launcher.
5. Construir `libsoup` com SQLite/nghttp2/libpsl e TLS funcional. Brotli, Zstd, docs, Vala, introspecção, sysprof, GSSAPI/NTLM e testes podem ser desabilitados se a inspeção do Meson confirmar que são opcionais.
6. Adicionar a receita WPE WebKit 2.54.5 com `PKG_DEPENDS_TARGET` fechado e opções explícitas para WPEPlatform Wayland; compilar por pacote, não imagem completa.
7. Validar os módulos TLS com uma requisição HTTPS real no runtime, não apenas pelo sucesso do build.

**Estado:** mecanismo de cross-build e receitas base auditados estaticamente; não há checkout ROCKNIX no host desta sessão, nenhum build foi iniciado, nenhuma receita foi criada/alterada no repositório ROCKNIX e o R36H permanece inalterado.

Fontes:
- https://github.com/ROCKNIX/distribution/blob/next/scripts/build
- https://github.com/ROCKNIX/distribution/blob/next/config/functions
- https://github.com/ROCKNIX/distribution/blob/next/packages/devel/glib/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/security/gnutls/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/addons/addon-depends/icu/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/textproc/libidn2/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/web/nghttp2/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/textproc/libxml2/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/databases/sqlite/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/security/libgcrypt/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/security/libgpg-error/package.mk
- https://github.com/GNOME/libsoup/blob/3.8.2/meson.build
- https://github.com/GNOME/glib-networking/blob/2.90.1/meson.build

## Manifesto de fontes e checksums verificados para o bloco de rede — 15/12/2026

Foram conferidos os arquivos de checksum publicados pelos projetos ou o digest SHA-256 do asset oficial do release. Estes valores ficam fixados para as futuras receitas, sujeitos a nova validação no download do host de build.

| Fonte | Versão | Arquivo | SHA-256 | Origem do checksum |
|---|---:|---|---|---|
| libtasn1 | 4.21.0 | `libtasn1-4.21.0.tar.gz` | `1d8a444a223cc5464240777346e125de51d8e6abf0b8bac742ac84609167dc87` | SHA-256 oficial publicado em Base64 no anúncio GNU, convertido para hexadecimal. |
| libpsl | 0.23.3 | `libpsl-0.23.3.tar.gz` | `93941f85a1e7bd593fa94f299233cb5dfc91cd144fd9a78a6ceb75001c5b03be` | Digest SHA-256 do asset do release oficial GitHub, tag 0.23.3 assinada/verificada. |
| glib-networking | 2.90.1 | `glib-networking-2.90.1.tar.xz` | `ea95636590098355a05e3027579dba1a9a950b05e456b2488ea03d82e4b6c18a` | Arquivo oficial GNOME `.sha256sum`. |
| libsoup | 3.8.2 | `libsoup-3.8.2.tar.xz` | `9e15633566bf262f052a7cd5b873538df83477b966ac5c7ca9705b2d0bad9570` | Arquivo oficial GNOME `.sha256sum`. |

### Observações de integridade e segurança

- libsoup 3.8.2 é a versão marcada como `LATEST-IS-3.8.2` no diretório oficial GNOME 3.8, com publicação em 13/12/2026.
- glib-networking 2.90.1 é marcada como versão atual do diretório GNOME 2.90, publicada em 23/10/2026. O NEWS oficial registra correções de segurança no backend GnuTLS, incluindo crescimento de memória durante handshake TLS; por isso não regredir para versões anteriores sem justificativa.
- libpsl 0.23.3 tem asset tarball oficial e assinatura separada; receita deve usar o arquivo do release, não um tarball GitHub gerado automaticamente.
- libtasn1 4.21.0 foi anunciado pelo GNU em 08/01/2026. A receita deve usar o tarball oficial e, se o host tiver GPG, verificar a assinatura detached além do checksum.
- O checksum confirma integridade do arquivo baixado em relação ao valor publicado; não prova segurança absoluta, compatibilidade ARM64 nem sucesso do build.

### Manifesto de download para as futuras receitas

```text
libtasn1:
https://ftp.gnu.org/gnu/libtasn1/libtasn1-4.21.0.tar.gz
sha256 1d8a444a223cc5464240777346e125de51d8e6abf0b8bac742ac84609167dc87

libpsl:
https://github.com/rockdaboot/libpsl/releases/download/0.23.3/libpsl-0.23.3.tar.gz
sha256 93941f85a1e7bd593fa94f299233cb5dfc91cd144fd9a78a6ceb75001c5b03be

glib-networking:
https://download.gnome.org/sources/glib-networking/2.90/glib-networking-2.90.1.tar.xz
sha256 ea95636590098355a05e3027579dba1a9a950b05e456b2488ea03d82e4b6c18a

libsoup:
https://download.gnome.org/sources/libsoup/3.8/libsoup-3.8.2.tar.xz
sha256 9e15633566bf262f052a7cd5b873538df83477b966ac5c7ca9705b2d0bad9570
```

Fontes:
- https://ftp.gnu.org/gnu/libtasn1/
- https://www.openwall.com/lists/oss-security/2026/01/08/5
- https://github.com/rockdaboot/libpsl/releases/tag/0.23.3
- https://download.gnome.org/sources/glib-networking/2.90/glib-networking-2.90.1.sha256sum
- https://download.gnome.org/sources/glib-networking/2.90/glib-networking-2.90.1.news
- https://download.gnome.org/sources/libsoup/3.8/libsoup-3.8.2.sha256sum
- https://download.gnome.org/sources/libsoup/3.8/

## Primeira camada de receitas package.mk e verificador de sysroot — 15/12/2026

Foram criados quatro rascunhos de receitas ROCKNIX e um verificador read-only dentro do próprio repositório Fire4Nix, para serem copiados posteriormente para um checkout ROCKNIX em host de build.

### Arquivos adicionados

- `packaging/rocknix/packages/libtasn1/package.mk`
  - libtasn1 4.21.0; autotools; shared; docs desligados; checksum verificado.
- `packaging/rocknix/packages/libpsl/package.mk`
  - libpsl 0.23.3; Meson; ICU escolhido explicitamente para IDNA; PSL builtin; docs/testes desligados; checksum do asset oficial.
- `packaging/rocknix/packages/glib-networking/package.mk`
  - glib-networking 2.90.1; GnuTLS habilitado; OpenSSL e integrações de proxy opcionais desligadas; testes desligados; checksum oficial GNOME.
- `packaging/rocknix/packages/libsoup/package.mk`
  - libsoup 3.8.2; GLib/nghttp2/SQLite/libpsl/zlib/glib-networking; Brotli/Zstd, GSSAPI/NTLM, docs/introspecção/Vala/sysprof/fuzzing/testes desligados; checksum oficial GNOME.
- `packaging/rocknix/check-wpe-sysroot.sh`
  - inventário read-only de headers, bibliotecas e metadados de pkg-config para o conjunto de dependências do WPE.
- `packaging/rocknix/README.md`
  - caminhos de destino no ROCKNIX, ordem de build, dependências reutilizadas e critérios de aceitação.

### Decisões importantes

- O caminho `packages/network` foi escolhido para libpsl e glib-networking; `packages/web` para libsoup; `packages/security` para libtasn1. O resolvedor ROCKNIX indexa os diretórios recursivamente, então esses destinos são válidos como organização proposta, embora ainda não tenham sido testados num checkout real.
- `libsoup` recebe `-Dtls_check=false` apenas para não tentar executar um teste de TLS durante cross-compilation sem exe-wrapper. Isso não desabilita TLS; a receita depende explicitamente de glib-networking e o runtime deve carregar seu módulo GIO GnuTLS. HTTPS real é critério obrigatório de aceitação.
- `libpsl` usa ICU em vez de libidn2 para evitar depender de libunistring standalone, cuja receita não foi encontrada. ICU target precisa ser validado no sysroot.
- O script `check-wpe-sysroot.sh` verifica presença de arquivos, não arquitetura ELF, ABI, símbolos, linkagem, módulos GIO ou TLS. É um filtro inicial e conservador; itens ausentes precisam ser analisados individualmente, pois alguns arquivos .pc são opcionais para certos detectores.

### Estado de implementação

**Rascunhos criados no Fire4Nix; ainda não são receitas aprovadas pelo ROCKNIX.** Nenhum arquivo foi copiado para o repositório ROCKNIX, nenhum build foi executado e nenhum pacote foi instalado no R36H. Antes de usar, executar validação sintática/estilo e testar em checkout limpo ROCKNIX `next` com `PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64`.

Fontes:
- https://github.com/BaltazarDH/Fire4nix/tree/feature/ssh-deploy-rocknix/packaging/rocknix
- https://github.com/ROCKNIX/distribution/blob/next/scripts/build
- https://github.com/ROCKNIX/distribution/blob/next/config/functions
- https://download.gnome.org/sources/libsoup/3.8/libsoup-3.8.2.sha256sum
- https://download.gnome.org/sources/glib-networking/2.90/glib-networking-2.90.1.sha256sum
- https://github.com/rockdaboot/libpsl/releases/tag/0.23.3
- https://www.openwall.com/lists/oss-security/2026/01/08/5

## WPE 2.54.5: plataforma Wayland, GPU process, sandbox e perfil inicial mínimo — 15/12/2026

A leitura integral dos blocos relevantes de `OptionsWPE.cmake`, `GStreamerDefinitions.cmake`, `GStreamerDependencies.cmake`, `GStreamerChecks.cmake` e `BubblewrapSandboxChecks.cmake` no tag exato `wpewebkit-2.54.5` levou a uma configuração inicial mais precisa.

### Configuração de plataforma selecionada

- WPEPlatform habilitado.
- Wayland habilitado: R36H tem Sway/Wayland ativo e o cliente Wayland 1.26.0 foi confirmado.
- Plataforma WPE DRM desabilitada; WPEPlatform Wayland é o backend de janela inicial.
- Plataforma headless desabilitada.
- API legacy libwpe desabilitada; Cog não será usado.
- API Qt desabilitada.
- `USE_LIBDRM=ON`, `USE_GBM=ON`, `ENABLE_GPU_PROCESS=ON`: mantidos para preservar o caminho de GPU process/GBM e a possibilidade de buffers acelerados. Isso requer libdrm, GBM/Mesa e a pilha Mali target.
- `USE_VULKAN=OFF`: Vulkan não será usado nesta primeira configuração; o benchmark comprovou GLES 3.2 no Mali-G31 e não precisamos introduzir uma segunda API gráfica.
- `ENABLE_GAMEPAD=ON`: Manette é opcional no CMake. Se não estiver presente, a API pode não ter backend Manette; Fire4Nix poderá continuar tratando os controles pelo seu próprio roteamento de input.
- `ENABLE_WEBXR=OFF` nesta primeira compilação; é recurso experimental e não necessário para o navegador básico.

### Sandbox Bubblewrap — manter habilitado

No Linux, OptionsWPE liga Bubblewrap sandbox por padrão. `BubblewrapSandboxChecks.cmake` exige:
- libseccomp com headers e biblioteca;
- executável bwrap >=0.3.1;
- executável xdg-dbus-proxy;
- durante cross-compilation, os dois executáveis precisam ser fornecidos por caminhos absolutos em `BWRAP_EXECUTABLE` e `DBUS_PROXY_EXECUTABLE`.

A receita experimental mantém `ENABLE_BUBBLEWRAP_SANDBOX=ON` e aponta para:
- `/storage/Fire4Nix/bin/bwrap`
- `/storage/Fire4Nix/bin/xdg-dbus-proxy`

ROCKNIX tem receitas para libseccomp 2.6.1, bubblewrap 0.11.2 e xdg-dbus-proxy 0.1.7. As receitas de bubblewrap e xdg-dbus-proxy têm `-sysroot`, mas são executáveis de runtime; não precisam ser detectadas como bibliotecas pelo CMake. libseccomp também tinha `-sysroot`, e por isso recebeu override específico para exportar SDK ao sysroot. O runtime ainda precisa provar suporte a user namespaces, seccomp, D-Bus proxy e permissões no kernel do R36H; o build não comprova isso.

### Perfil inicial sem mídia para reduzir o primeiro build

O CMake WPE 2.54.5 habilita GStreamer, vídeo, WebAudio, media stream/recorder e alguns recursos por padrão. ROCKNIX tem GStreamer 1.29.2, mas sua receita de gst-plugins-base desliga vários plugins (app, áudio, GL etc.) na configuração padrão. Um build de WPE com mídia ligada falharia até existir um override específico para reativar os componentes app/pbutils/video/tag/gl/audio/fft e mpegts.

Para não bloquear o primeiro navegador em uma segunda grande pilha, a receita inicial Fire4Nix desliga:
- `USE_GSTREAMER`, `ENABLE_VIDEO`, `ENABLE_WEB_AUDIO`;
- `ENABLE_WEB_CODECS`, `ENABLE_MEDIA_STREAM`, `ENABLE_MEDIA_RECORDER`, `ENABLE_MEDIA_SESSION`, `ENABLE_WEB_RTC`;
- fala/speech synthesis e Flite.

**Limitação explícita do primeiro marco:** não haverá reprodução de vídeo, áudio de páginas nem WebAudio. HTML, CSS, JavaScript, imagens e navegação continuam no escopo. Depois de validar inicialização, rendering, input e consumo de RAM, a mídia será ativada numa etapa separada com overrides GStreamer adequados.

Também foram desligados recursos opcionais sem receitas ROCKNIX confirmadas no inventário: spellcheck/Enchant, AVIF, JPEG XL, WOFF2, libhyphen, libbacktrace e Sysprof. ATK/ATK bridge, XSLT e LCMS foram mantidos porque há receitas ROCKNIX correspondentes. Introspection, docs e journald foram desligados para reduzir ferramentas e dependências de build.

### Correção crítica: semântica de PKG_BUILD_FLAGS=-sysroot

A leitura do `scripts/build` na branch ROCKNIX `next` confirmou:
- por padrão, pacotes target são instalados tanto em `INSTALL` quanto no sysroot temporário;
- `PKG_BUILD_FLAGS=-sysroot` desativa especificamente a cópia de headers/libs/metadata para o sysroot compartilhado;
- o conteúdo final do pacote ainda é instalado em `INSTALL`.

Por isso, a presença de uma receita não significa que o CMake consiga encontrar o SDK.

### Overrides de projeto criados para exportar SDK

Foram adicionados quatro overrides locais sob `packaging/rocknix/overrides/projects/ROCKNIX/packages/`:
- ICU: remove somente `-sysroot` da receita addon-depends.
- HarfBuzz ICU: remove somente `-sysroot` da variante chrome-depends, necessária para `find_package(HarfBuzz COMPONENTS ICU)`.
- libseccomp: remove somente `-sysroot`, necessário para BubblewrapSandboxChecks.
- wayland-protocols: remove somente `-sysroot`, necessário para `find_package(WaylandProtocols 1.24)`.

Esses overrides são locais ao projeto e não alteram receitas globais. A resolução de pacote local tem precedência sobre a receita global. Devem ser testados em checkout ROCKNIX limpo e a resolução efetiva do pacote deve ser inspecionada antes do build.

### Receita WPE criada

`packaging/rocknix/packages/wpewebkit/package.mk` fixa:
- WPE WebKit 2.54.5 e SHA-256 oficial `f9b8bad19d2873a5a433b2d69877319ad1d910cb10fce7d35e2ae8ac42f6f77c`;
- WPEPlatform Wayland;
- GPU process + GBM + libdrm + Mesa + libmali;
- Bubblewrap sandbox;
- dependências SDK e pacote de input/acessibilidade;
- perfil mínimo sem GStreamer/mídia.

A receita de libmali em ROCKNIX para RK3326 seleciona o driver ARM Mali correspondente à família do dispositivo e instala o runtime EGL/GLES; Mesa fornece GBM. O pacote libmali tem dependências adicionais (incluindo componentes Vulkan) no recipe RK3326, mesmo que WPE esteja com `USE_VULKAN=OFF`; o build poderá trazer essas dependências transitivamente. Não substituir a biblioteca Mali do firmware pelo Mesa genérico.

### Verificação do sysroot

O script `packaging/rocknix/check-wpe-sysroot.sh` foi ampliado para verificar headers, bibliotecas e pkg-config de:
- GLib/GIO, HarfBuzz ICU, ICU, libxml2, libsoup, libpsl, SQLite, nghttp2, libgcrypt, libgpg-error, libtasn1;
- JPEG, PNG estático PIC, WebP demux, libepoxy, EGL/GLES, Mali hook/runtime;
- libdrm/GBM, Wayland/Wayland EGL, xkbcommon, ATK/ATK bridge, libxslt, LCMS;
- libseccomp e metadados de Wayland protocols.

O script é inventário de presença, não valida arquitetura ELF, ABI, símbolo, linkagem ou runtime. A presença de PNG estático é aceita porque a receita ROCKNIX constrói libpng static-only com PIC. O script ainda não foi executado num sysroot de build real.

**Estado:** quatro receitas de dependência, quatro overrides, uma receita WPE e um script de verificação foram criados no Fire4Nix. Nenhum foi compilado, copiado para ROCKNIX ou instalado no R36H. A primeira versão não terá áudio/vídeo; isso é intencional para isolar o bring-up do navegador.

Fontes:
- https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/cmake/OptionsWPE.cmake
- https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/cmake/GStreamerDefinitions.cmake
- https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/cmake/GStreamerDependencies.cmake
- https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/cmake/GStreamerChecks.cmake
- https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/cmake/BubblewrapSandboxChecks.cmake
- https://github.com/ROCKNIX/distribution/blob/next/scripts/build
- https://github.com/ROCKNIX/distribution/blob/next/packages/graphics/libmali/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/projects/ROCKNIX/packages/graphics/mesa/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/security/libseccomp/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/addons/addon-depends/flatpak-depends/bubblewrap/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/addons/addon-depends/flatpak-depends/xdg-dbus-proxy/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/wayland/wayland-protocols/package.mk

### Host toolchain audit and unifdef

The official ROCKNIX build container Dockerfile installs host `perl`, `gperf` and Python 3; the distribution has target/host recipes for CMake, Ninja, Bison and Flex. The initial WPE recipe declares `cmake:host`, `ninja:host`, `Python3:host`, `bison:host` and `flex:host`. It sets `USE_SYSTEM_UNIFDEF=OFF` because the standard ROCKNIX Dockerfile does not install an `unifdef` host package; the WPE source option allows avoiding a system-provided unifdef. This option has not yet been tested in the ROCKNIX cross-build.

No Ruby dependency was added: it was not confirmed as a required WPE CMake host tool, and the standard ROCKNIX container does not install Ruby. If configure/build reveals a missing Ruby tool, add it deliberately rather than declaring an unverified package name.

## Script de aplicação do overlay no checkout ROCKNIX

Criado `packaging/rocknix/apply-overlay.sh` para copiar as cinco receitas (libtasn1, libpsl, glib-networking, libsoup, wpewebkit) e quatro overrides de SDK para um checkout ROCKNIX. O script valida a existência de `scripts/build`, cria diretórios de destino e recusa sobrescrever arquivos existentes. Ele é destinado a um host de build e não deve ser executado no R36H. O script apenas copia arquivos; não compila, instala nem altera o firmware.

Fonte: https://github.com/BaltazarDH/Fire4nix/blob/feature/ssh-deploy-rocknix/packaging/rocknix/apply-overlay.sh

## Launcher mínimo Fire4Nix com WPEPlatform — 15/12/2026

Foi adicionado um primeiro executável de integração:
- `packaging/rocknix/launcher/fire4nix-launcher.c`
- `packaging/rocknix/launcher/Makefile`
- receita `packaging/rocknix/packages/fire4nix-launcher/package.mk`

O launcher usa a API WPEPlatform 2.54+:
- força `WPE_PLATFORM=wayland` antes de inicializar WebKit;
- cria `WebKitWebView` sem backend manual, deixando WPEPlatform selecionar/conectar o display Wayland padrão;
- obtém `WPEView` por `webkit_web_view_get_wpe_view()`;
- obtém o `WPEToplevel`, define o título `Fire4Nix` e solicita fullscreen;
- encerra o loop ao receber o sinal `closed` da view, SIGINT ou SIGTERM;
- aceita URI como argumento; se não houver esquema, acrescenta `https://`.

A receita manual compila com o toolchain ROCKNIX e `pkg-config --cflags --libs wpe-webkit-2.0`, depende de `wpewebkit` e instala o binário em `/usr/bin/fire4nix-launcher` dentro do pacote. O overlay agora copia a receita e os arquivos fonte para `packages/web/fire4nix-launcher/`.

**Limitação atual:** é um launcher mínimo para validar o engine, sem barra de endereço, abas, histórico, bookmarks ou UI de navegador. Não foi compilado nem executado. A interface do navegador será construída depois de comprovar o primeiro frame Wayland e navegação HTTPS.

## Runtime relocável: subprocessos WebKit, TLS GIO e diretórios persistentes — 15/12/2026

A leitura do código exato WPE 2.54.5 confirmou que o WebKit localiza os subprocessos por `WEBKIT_EXEC_PATH` antes de recorrer ao diretório compilado `PKGLIBEXECDIR`. Nomes de processo da plataforma WPE:
- `WPEWebProcess`
- `WPENetworkProcess`
- `WPEGPUProcess` (porque ENABLE_GPU_PROCESS permanece ON)

A configuração do bundle usa `/storage/Fire4Nix/libexec` para esses três executáveis. A variável é usada somente quando os arquivos existem nesse diretório; por isso o futuro estágio de deploy precisa copiar os processos para lá.

Foi adicionado `packaging/rocknix/launcher/fire4nix-browser.sh`, wrapper que:
- fixa `WPE_PLATFORM=wayland`;
- define `WEBKIT_EXEC_PATH=/storage/Fire4Nix/libexec`;
- acrescenta `/storage/Fire4Nix/lib/gio/modules` a `GIO_EXTRA_MODULES`, para carregar o backend GnuTLS de glib-networking;
- acrescenta `/storage/Fire4Nix/lib` a `LD_LIBRARY_PATH`;
- coloca `XDG_CONFIG_HOME`, `XDG_CACHE_HOME` e `XDG_DATA_HOME` em diretórios persistentes dentro de /storage;
- executa `/storage/Fire4Nix/bin/fire4nix-launcher`.

A receita `fire4nix-launcher` agora instala o wrapper em `/usr/bin/fire4nix-browser` dentro do pacote e o overlay copia o script fonte. O estágio final terá de copiar o wrapper, o launcher, os três subprocessos, libs WPE/HTTP/TLS e o módulo GIO. Bibliotecas de GPU/Mali, EGL/GLES, GBM, Wayland e DRM não devem ser substituídas por cópias genéricas do bundle; o alvo deve usar a pilha do ROCKNIX já validada no dispositivo.

O launcher C força `WPE_PLATFORM=wayland`, cria WebKitWebView sem backend manual, obtém WPEView, pede fullscreen pelo WPEToplevel e fecha pelo sinal `closed`/SIGINT/SIGTERM. O callback `load-failed` respeita o retorno `gboolean` da assinatura WebKit. O callback `load-failed` retorna gboolean conforme a assinatura real do WebKit API.

**Estado:** wrapper e launcher escritos; ainda não compilados. Nenhum pacote foi copiado para o aparelho.

Fontes:
- https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/WebKit/Shared/glib/ProcessExecutablePathGLib.cpp
- https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/WebKit/PlatformWPE.cmake
- https://wpewebkit.org/blog/2026-10-06-wpe-platform.html
- https://wpewebkit.org/about/faq.html

### Ajuste do Makefile do launcher

O Makefile agora consulta `wpe-webkit-2.0` e `gio-unix-2.0`; este segundo módulo fornece o header/API `glib-unix.h` usado por `g_unix_signal_add()`. A receita launcher instala o binário e o wrapper `fire4nix-browser`. O overlay copia os três arquivos de launcher (C, Makefile e shell wrapper).

### Correção do fluxo de criação do display

O launcher foi simplificado para seguir o fluxo de seleção automática documentado do WPEPlatform: define `WPE_PLATFORM=wayland` e cria `WebKitWebView` sem passar a propriedade `display`. O WPEPlatform instancia/conecta o backend Wayland padrão. Depois o launcher obtém o `WPEView`, define o título e solicita fullscreen via `WPEToplevel`. Isso substitui uma versão intermediária da documentação que mencionava `wpe_display_get_default()` e a propriedade `display`; esses passos não estão mais no código atual.

## Auditoria final de checksums e licença das receitas

Os checksums usados nos dois pacotes novos foram conferidos contra fontes independentes:
- libtasn1 4.21.0: o anúncio oficial GNU publica SHA-256 Base64 `HYpESiI8xUZCQHdzRuEl3lHY5qvwuLrHQqyEYJFn3Ic=`; o valor hexadecimal usado no `package.mk` é `1d8a444a223cc5464240777346e125de51d8e6abf0b8bac742ac84609167dc87`. O `configure` dessa versão confirma `--disable-doc`, `--disable-static` e `--enable-shared`.
- libpsl 0.23.3: SHA-256 do tarball de release `93941f85a1e7bd593fa94f299233cb5dfc91cd144fd9a78a6ceb75001c5b03be`, confirmado pelo índice de fonte e patch Buildroot. A licença foi corrigida para incluir MIT e BSD-3-Clause devido ao código Chromium incluído.

Fontes:
- https://www.openwall.com/lists/oss-security/2026/01/08/5
- https://fossies.org/linux/misc/libtasn1-4.21.0.tar.gz/index_t.html
- https://fossies.org/linux/privat/libpsl-0.23.3.tar.gz/index_t.html
- https://lists.buildroot.org/pipermail/buildroot/2026-August/807706.html
