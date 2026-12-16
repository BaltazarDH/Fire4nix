# Fire4Nix

Navegador leve para portáteis ROCKNIX/RK3326, executado diretamente por scripts Shell (.sh). Não é um aplicativo Android e não requer APK.

> Estado: protótipo de integração. Ainda não é um navegador validado no R36S/R36H físico.

Para a compilação experimental WPE destinada ao R36H, consulte [`packaging/rocknix/README.md`](packaging/rocknix/README.md). O runtime só deve ser instalado a partir de um artifact `fire4nix-launcher` com build e validação AArch64 aprovados; ainda exige teste físico de Wayland, sandbox, HTTPS, controles e memória.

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

Para continuar o trabalho de WPE sem depender do Codespace, consulte [`docs/STATUS_COMPLETO.md`](docs/STATUS_COMPLETO.md), [`docs/BUILD_REPRODUCIBLE.md`](docs/BUILD_REPRODUCIBLE.md), [`docs/DEPENDENCIES_ROCKNIX.md`](docs/DEPENDENCIES_ROCKNIX.md) e [`docs/RELATORIO_SYNCHRONIZACAO.md`](docs/RELATORIO_SYNCHRONIZACAO.md).

A auditoria estática confirmou a sintaxe principal do perfil gptokeyb contra o código upstream consultado. A sensibilidade do analógico não foi alterada: depende de teste físico no R36S/R36H.

O repositório é uma base nova e seletiva, não uma migração integral do repositório histórico Baltdh/Fire4nix.

## Registro de diagnóstico físico — ROCKNIX R36H (2026-12-15)

Este registro separa observações feitas no console do que ainda precisa ser testado. O equipamento está acessível pelo TerminalHUB com privilégios root.

### Plataforma e sessão gráfica confirmadas

- Kernel: Linux 7.1.2; arquitetura: aarch64; glibc 2.44.
- Device tree: `gameconsole,r35s`, `gameconsole,r36s`, `rockchip,rk3326` (RK3326).
- Sessão: Sway 1.11 sobre Wayland; `WAYLAND_DISPLAY=wayland-1`; socket disponível em `/var/run/0-runtime-dir/wayland-1`.
- Saída física: `DSI-1`, 640×480 a 59.936 Hz; modos adicionais reportados: 75.033 Hz e 50.022 Hz.
- DRM: `/dev/dri/card0`, driver `rockchip-drm`; módulo `mali_kbase` carregado.
- O diagnóstico foi executado como UID 0. Isso deve ser considerado ao avaliar o sandbox do futuro navegador.

### GPU e Vulkan confirmados

- GPU identificada por `vulkaninfo`: Mali-G31 integrada, vendor ID `0x13b5`, device ID `0x70930000`.
- Driver Vulkan: ARM proprietário, `g29p1-12eac0`; API reportada pela GPU: Vulkan 1.3.303.
- A enumeração Vulkan identifica a GPU, mas ainda não comprova apresentação de frames numa janela Wayland nem aceleração do navegador.
- O loader Vulkan emite avisos de JSON inválido para `/usr/share/vulkan/icd.d/panfrost_icd.aarch64.json` e `panfrost_icd.armv8-a.lib32.json`. Não editar/remover esses arquivos sem investigação específica.
- Também aparece aviso de ausência de `/sys/module/bifrost_kbase/parameters/large_page_conf`; não foi demonstrado que seja fatal.

### EGL, GLES e bibliotecas

- Presentes em `/usr/lib`: `libEGL.so.1`, `libEGL_mesa.so.0`, `libGLESv1_CM.so.1`, `libGLESv2.so.2`, `libmali.so.1`, `libmali-hook.so.1`, `libgbm.so.1` e bibliotecas Wayland.
- `ldd /usr/lib/libEGL.so.1` resolve `libmali-hook.so.1` e `libmali.so.1`, além de `libdrm.so.2`. É evidência de ligação da EGL principal às bibliotecas ARM, mas não prova que um contexto EGL Wayland seja criado com sucesso.
- `ldd /usr/lib/libEGL_mesa.so.0` resolve Gallium (`libgallium-26.2.4.so`), GBM, X11/XCB e Wayland; também lista `libmali-hook.so.1` e `libmali.so.1`. A presença dessas dependências não identifica, por si só, o renderer ativo.
- O único manifesto encontrado em `/usr/share/glvnd/egl_vendor.d/` foi `50_mesa.json`, cujo `library_path` é `libEGL_mesa.so.0`. Não concluir apenas desse manifesto qual biblioteca é carregada por cada aplicação.
- Ainda não foi obtido `EGL_VENDOR`, `GL_RENDERER`, `GL_VERSION` nem resultado de criação de contexto EGL/GLES sob Wayland.

### Ferramentas e motores encontrados

- Disponíveis: `/usr/bin/vulkaninfo`, `/usr/bin/glxinfo`, `/usr/bin/wlr-randr`, `/usr/bin/swaymsg`, `/usr/bin/modetest`, `/usr/bin/glmark2-es2-wayland`, `curl`, `wget`, `gptokeyb` e `pgrep`.
- Não encontrados no PATH: `eglinfo`, `es2_info`, `kmscube`, `wayland-info`, `weston-info`, `gcc`, `cog`, `wpe-launcher`, `wpewebkit-mini-browser`, Chromium, Firefox e Flatpak.
- `glmark2-es2-wayland` foi executado com sucesso em 2026-12-15. O benchmark criou contexto OpenGL ES 3.2 e renderizou cenas via Wayland com `GL_VENDOR=ARM`, `GL_RENDERER=Mali-G31` e `GL_VERSION=OpenGL ES 3.2 v1.g29p1-12eac0.d033ab2a431b2d440b7c941a0e8e1ffa`. A janela do benchmark foi reportada como 800×600 (windowed), embora o display físico seja 640×480. Pontuação global: 269. FPS variaram por cena: 14–437 nas cenas reportadas. Isso confirma criação de contexto e renderização OpenGL ES no caminho Wayland; não confirma ainda desempenho de navegador, aceleração de composição de páginas ou estabilidade prolongada.
- Perfil de controle `input/fire4nix.gptk` presente e auxiliar disponível; processo gptokeyb não estava ativo durante o diagnóstico.

### Benchmark OpenGL ES via Wayland — executado com sucesso (2026-12-15)

Comando executado no console:

```sh
glmark2-es2-wayland
```

Saída relevante observada:

```text
glmark2 2023.01
GL_VENDOR: ARM
GL_RENDERER: Mali-G31
GL_VERSION: OpenGL ES 3.2 v1.g29p1-12eac0.d033ab2a431b2d440b7c941a0e8e1ffa
Surface Config: buf=32 r=8 g=8 b=8 a=8 depth=24 stencil=0 samples=0
Surface Size: 800x600 windowed
glmark2 Score: 269
```

Resultados por cena (FPS): build VBO off 287 / on 362; texture nearest 409 / linear 412 / mipmap 433; shading gouraud 287 / blinn-phong-inf 281 / phong 251 / cel 248; bump high-poly 141 / normals 433 / height 420; effect2d kernel simples 370 / kernel 5×5 132; pulsar 437; desktop blur 114 / shadow 297; buffer map sem interleave 60 / subdata 59 / map com interleave 96; ideas 134; jellyfish 257; terrain 14; shadow 122; refract 29; conditionals 395 / 334 / 397; function low 374 / medium 291; loop 363 / 365 / 333.

Interpretação e limites:

- **Confirmado:** o processo executou o benchmark, obteve `GL_VENDOR=ARM`, `GL_RENDERER=Mali-G31`, versão OpenGL ES 3.2 e produziu resultados de renderização. Há um caminho funcional de contexto/renderização OpenGL ES no ambiente Wayland do equipamento.
- **Confirmado:** o driver reportou `arm_release_ver: g29p1-12eac0, rk_so_ver: 5`.
- **Aviso não fatal neste teste:** não foi possível abrir `/sys/module/bifrost_kbase/parameters/large_page_conf`; apesar disso, o benchmark prosseguiu até a pontuação final.
- A pontuação 269 e os FPS são resultados do glmark2, não uma previsão direta da taxa de quadros do navegador. Cenas com cargas distintas variaram bastante; terreno (14 FPS) e refração (29 FPS) são particularmente pesadas.
- A superfície do benchmark reportou 800×600 windowed, enquanto o display físico DSI-1 foi diagnosticado em 640×480. Investigar dimensionamento/área de janela no teste de interface real; não alterar a resolução do sistema agora.
- **Ainda não confirmado:** aceleração de um motor WebKit/Chromium, composição de páginas, decodificação de vídeo, consumo de RAM, estabilidade em uso prolongado ou compatibilidade de APIs Web modernas.

Próxima etapa: selecionar e validar o motor de navegador compatível com a RAM disponível, mantendo o compositor Wayland e o driver atual. Não alterar bibliotecas EGL, manifestos Vulkan nem driver Mali com base apenas neste aviso.
### Memória RAM do ROCKNIX R36H — diagnóstico físico (2026-12-15)

Comando executado: `free -h`.

```text
               total        used        free      shared  buff/cache   available
Mem:           981Mi       428Mi       151Mi        11Mi       486Mi       553Mi
Swap:             0B          0B          0B
```

Interpretação:

- RAM total reportada: 981 MiB.
- Em uso no instante da coleta: 428 MiB.
- Livre imediatamente: 151 MiB.
- Buffers/cache: 486 MiB.
- Disponível estimado pelo kernel: 553 MiB.
- Swap configurado/ativo reportado: 0 B.
- Para dimensionar o navegador, usar `available` como referência inicial, não `free`; ainda assim, não assumir que os 553 MiB podem ser consumidos integralmente, pois o compositor Sway, serviços do ROCKNIX e o próprio sistema precisam permanecer operacionais.
- A ausência de swap aumenta o risco de encerramento por falta de memória (OOM) se o motor ou as páginas consumirem RAM excessiva.

Decisão provisória: priorizar a investigação de WPE WebKit/Cog como candidato leve e medir seu consumo real antes de adotá-lo. Chromium permanece candidato de maior risco de memória neste equipamento, mas nenhuma comparação prática foi feita ainda. Não instalar motor nem criar swap sem avaliar primeiro suporte, espaço de armazenamento e comportamento do ROCKNIX.

### Armazenamento do ROCKNIX R36H — diagnóstico físico (2026-12-15)

Comando executado: `df -h /storage /usr /tmp`.

```text
Filesystem                Size      Used Available Use% Mounted on
/dev/mmcblk1p2           56.0G     13.0G     43.0G  23% /storage
/dev/loop0                1.3G      1.3G         0 100% /
tmpfs                   490.8M     12.0K    490.8M   0% /tmp
```

Interpretação e decisões:

- `/storage`: 56,0 GB totais, 13,0 GB usados e 43,0 GB disponíveis. É o local adequado para arquivos do Fire4Nix, motor do navegador, perfis e caches persistentes, respeitando a organização do ROCKNIX.
- `/usr` pertence ao filesystem raiz `/`, em `/dev/loop0`: 1,3 GB, 100% ocupado, sem espaço disponível reportado. Não instalar bibliotecas nem gravar arquivos em `/usr`; não tentar expandir ou modificar a imagem raiz.
- `/tmp`: tmpfs de 490,8 MB, praticamente vazio no instante da coleta. É armazenamento temporário em memória, não espaço persistente; downloads/extrações grandes nele podem pressionar a RAM.
- Considerando 981 MiB de RAM, 553 MiB disponíveis na coleta anterior e swap inexistente, planejar downloads e extrações com baixo uso de memória. Preferir baixar arquivos diretamente para `/storage` e evitar descompactação integral em `/tmp`.
- O espaço persistente disponível é suficiente em princípio para armazenar um motor, mas não comprova compatibilidade binária, dependências, tamanho final instalado ou consumo de RAM em execução.

Restrições de implantação: não usar o filesystem raiz cheio como destino; não instalar pacotes do sistema neste estágio; manter os dados do aplicativo em `/storage/Fire4Nix` ou subdiretórios próprios e validar permissões/montagem antes de definir cache e perfil.

### Montagem dos filesystems do ROCKNIX R36H (2026-12-15)

Comando executado: `mount | grep -E ' /storage | /tmp | on / '`.

```text
/dev/loop0 on / type squashfs (ro,relatime,errors=continue)
/dev/mmcblk1p2 on /storage type ext4 (rw,noatime)
tmpfs on /tmp type tmpfs (rw,nosuid,nodev,nr_inodes=1048576)
```

Conclusões:

- `/` é uma imagem SquashFS somente leitura (`ro`). Isso confirma que não devemos tentar instalar ou alterar componentes do sistema na raiz; a partição cheia é também imutável pelo modo de montagem observado.
- `/storage` é ext4 montado para leitura e escrita (`rw,noatime`). As opções exibidas não incluem `noexec`, portanto não há bloqueio `noexec` declarado nessa montagem. Isso favorece manter e executar o Fire4Nix e, se compatível, um motor portátil em `/storage`; ainda é necessário validar permissões e execução de um binário específico antes de depender disso.
- `/tmp` é tmpfs com `rw,nosuid,nodev`; não é persistente e não deve ser usado para armazenar o motor instalado.
- Estratégia de implantação: manter aplicação, binários portáteis, perfis e cache persistente sob `/storage/Fire4Nix` (ou diretório dedicado ali), sem gravar em `/usr` ou na raiz SquashFS. Não alterar opções de montagem.

### Ferramentas locais para inspeção de binários (2026-12-15)

Comando executado no R36H:

```sh
command -v tar gzip xz zstd patchelf readelf
```

Saída:

```text
/usr/bin/tar
/usr/bin/gzip
/usr/bin/xz
/usr/bin/patchelf
/usr/bin/readelf
```

Conclusões:

- Disponíveis: `tar`, `gzip`, `xz`, `patchelf` e `readelf`.
- `zstd` não foi encontrado no PATH pelo comando acima. Isso não impede trabalhar com arquivos TAR, GZIP ou XZ; apenas não devemos presumir suporte local a arquivos Zstandard.
- `readelf` permite inspecionar arquitetura, cabeçalhos ELF e dependências declaradas de binários ARM64.
- `patchelf` está disponível para diagnóstico/ajustes de intérprete e caminhos de bibliotecas, mas não devemos alterar binários de terceiros antes de identificar incompatibilidades concretas.
- `tar`, `gzip` e `xz` permitem extrair formatos comuns diretamente no armazenamento persistente. Fazer extrações de teste em diretório isolado sob `/storage`, nunca em `/usr` ou na raiz SquashFS.

Próxima etapa: identificar a arquitetura e as dependências dinâmicas do ambiente e validar a compatibilidade de um pacote portátil ARM64. Ainda não foi instalado nem executado qualquer motor de navegador.

### Ferramentas ELF e inspeção de executáveis (2026-12-15)

Comando executado:

```sh
command -v ldd file objdump
```

Saída:

```text
/usr/bin/ldd
/usr/bin/file
```

Conclusões:

- Disponíveis: `ldd` e `file`.
- `objdump` não foi encontrado no PATH.
- Em conjunto com `readelf` (confirmado no diagnóstico anterior), já temos ferramentas suficientes para identificar o formato/arquitetura de um executável e examinar seu cabeçalho ELF, carregador dinâmico e dependências.
- `ldd` deve ser usado apenas em executáveis confiáveis do próprio ROCKNIX ou em binários cuja origem foi verificada; para pacotes externos, começar por `file` e `readelf`, sem executar o binário.

Próxima etapa: inspecionar o executável local `glmark2-es2-wayland` para registrar arquitetura, tipo ELF e dependências do ambiente gráfico. Isso servirá como referência de compatibilidade para avaliar o motor do navegador.

### Executável gráfico de referência — ELF ARM64 (2026-12-15)

Comando executado:

```sh
file /usr/bin/glmark2-es2-wayland
```

Saída:

```text
/usr/bin/glmark2-es2-wayland: ELF 64-bit LSB executable, ARM aarch64, version 1 (GNU/Linux), dynamically linked, interpreter /lib/ld-linux-aarch64.so.1, for GNU/Linux 6.10.0, stripped
```

Conclusões confirmadas:

- O benchmark gráfico que já executou com sucesso é um binário ELF de 64 bits para ARM AArch64.
- É dinamicamente ligado e usa o carregador ELF `/lib/ld-linux-aarch64.so.1`.
- A indicação `for GNU/Linux 6.10.0` é informação do binário; isoladamente, não prova incompatibilidade com o kernel 7.1.2 do ROCKNIX.
- Este executável é uma referência local útil para comparar arquitetura e carregador de futuros pacotes. Ainda falta levantar sua lista efetiva de bibliotecas compartilhadas.
- O comando foi repetido e retornou a mesma identificação nas duas execuções.

Próxima etapa: consultar as dependências resolvidas desse executável de referência com `ldd`. Não executar nem instalar qualquer navegador externo nesta fase.

### Dependências dinâmicas do benchmark Wayland (2026-12-15)

Comando executado:

```sh
ldd /usr/bin/glmark2-es2-wayland
```

Bibliotecas resolvidas:

```text
linux-vdso.so.1
libwayland-client.so.0 => /usr/lib/libwayland-client.so.0
libwayland-cursor.so.0 => /usr/lib/libwayland-cursor.so.0
libwayland-egl.so.1 => /usr/lib/libwayland-egl.so.1
libjpeg.so.8 => /usr/lib/libjpeg.so.8
libpng16.so.16 => /usr/lib/libpng16.so.16
libstdc++.so.6 => /usr/lib/libstdc++.so.6
libm.so.6 => /usr/lib/libm.so.6
libgcc_s.so.1 => /usr/lib/libgcc_s.so.1
libc.so.6 => /usr/lib/libc.so.6
libz.so.1 => /usr/lib/libz.so.1
/lib/ld-linux-aarch64.so.1 => /usr/lib/ld-linux-aarch64.so.1
```

Conclusões:

- As dependências diretas resolvidas incluem Wayland client, cursor e EGL, além da biblioteca C/C++, matemática, compressão e codecs de imagem.
- O carregador AArch64 está presente e resolve corretamente o conjunto de dependências deste benchmark.
- `ldd` não listou `libEGL` nem `libGLES` como dependências diretas. Isso não contradiz o benchmark: o programa ou uma biblioteca intermediária pode carregar APIs gráficas dinamicamente em tempo de execução.
- Esta lista é a linha de base de um aplicativo Wayland/OpenGL ES funcional, não uma lista completa de dependências exigidas por WPE WebKit/Cog ou Chromium.
- O aviso de locale `C.UTF-8` ausente voltou a aparecer, sem impedir a resolução das bibliotecas. Não alterar o locale por enquanto.

Próxima etapa: inspecionar a seção dinâmica ELF do benchmark (`NEEDED`, `RPATH` e `RUNPATH`) para distinguir dependências declaradas e caminhos de busca. Nenhuma biblioteca do sistema será modificada.

### Instalação Fire4Nix no equipamento

- Instalação online concluída com `ONLINE_INSTALL_OK=1` em `/storage/Fire4Nix`.
- Referência instalada: `f549b22d5e0d2afbd6b3003e80e9b6d3dfc2d90c775183b8345e0460a3b82ffe`.
- Backup preservado: `/storage/Fire4Nix.backup.20261215003243`.
- O instalador não instalou pacotes e não iniciou o navegador. Não é necessário repetir a instalação para continuar os testes.
- Aviso de locale `LC_ALL=C.UTF-8` ausente aparece no shell; não impediu os diagnósticos nem a instalação. Não alterar o locale do sistema por enquanto.

### Próximo procedimento de diagnóstico

Executar o benchmark Wayland já presente, sem alterar o sistema:

```sh
glmark2-es2-wayland
```

Registrar a saída completa, especialmente renderer, versão OpenGL ES, erros EGL/Wayland e resultado/FPS. Se abrir uma janela, observar se ela aparece no display e encerra normalmente com `Esc` ou `Ctrl+C` pelo terminal.

Não instalar navegador nem trocar bibliotecas/manifestos EGL antes desse resultado. O próximo objetivo é comprovar criação de contexto e renderização OpenGL ES no Wayland; só depois comparar WPE/Cog e Chromium para este hardware de 1 GB de RAM.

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

### Inspeção ELF do benchmark Wayland — 2026-12-15

Comando executado no R36H:
`readelf -d /usr/bin/glmark2-es2-wayland`

Dependências dinâmicas declaradas no segmento `DT_NEEDED`:
- `libwayland-client.so.0`
- `libwayland-cursor.so.0`
- `libwayland-egl.so.1`
- `libjpeg.so.8`
- `libpng16.so.16`
- `libstdc++.so.6`
- `libm.so.6`
- `libgcc_s.so.1`
- `libc.so.6`

O segmento dinâmico também contém tabelas de relocação RELA, informação de versões de símbolos (`VERNEED`, `VERSYM`) e arrays de inicialização/finalização. O executável não declara diretamente `libEGL` ou `libGLES` em `DT_NEEDED`; isso é compatível com carregamento dinâmico dessas APIs, mas não prova por si só qual biblioteca é aberta em execução. O teste anterior comprova que o benchmark cria contexto e renderiza GLES 3.2 via Wayland.

Conclusão: o benchmark é uma referência útil para ABI AArch64, Wayland e dependências de runtime, mas suas dependências não representam a lista completa necessária a um navegador. Próxima etapa: identificar como o executável resolve EGL/GLES em runtime e comparar o ambiente de execução antes de selecionar o motor do navegador.

### Símbolos de carregamento dinâmico EGL/GLES — 2026-12-15

Comando executado:
`readelf -Ws /usr/bin/glmark2-es2-wayland | grep -Ei 'dlopen|dlsym|eglGet|eglInitialize|eglCreate|glGetString'`

Resultado:
- Símbolos indefinidos encontrados: `dlsym@GLIBC_2.34` e `dlopen@GLIBC_2.34`.
- Nenhum dos nomes EGL/GLES consultados apareceu nesse filtro.

Interpretação: o executável usa carregamento dinâmico de bibliotecas/símbolos, mas esta saída isolada não identifica o nome do módulo carregado nem confirma que EGL/GLES sejam resolvidos por essas chamadas específicas. O próximo teste é procurar strings relacionadas a EGL/GLES e nomes de bibliotecas no binário.

### Strings do benchmark: EGL/GLES e Wayland — 2026-12-15

Comando:
`strings /usr/bin/glmark2-es2-wayland | grep -Ei 'libEGL|libGLES|EGL_|GLES|wayland|glGetString'`

Referências encontradas no binário:
- Bibliotecas: `libEGL.so`, `libEGL.so.1`, `libGLESv2.so`, `libGLESv2.so.2`.
- Wayland EGL: `wl_egl_window_create`, `wl_egl_window_resize`, `wl_egl_window_destroy`.
- Extensões/plataformas EGL: `EGL_KHR_platform_wayland`, `EGL_KHR_platform_gbm`, `EGL_KHR_platform_x11`, `EGL_EXT_platform_base`.
- Símbolo GL: `glGetString`.
- Mensagem interna: `Loading GLESv2 entry points failed.`

Interpretação: o executável contém referências explícitas aos nomes genéricos das bibliotecas EGL e GLESv2 e às interfaces de janela Wayland. Isso reforça a evidência de que o benchmark usa EGL/GLES com integração Wayland. A presença de strings não revela, sozinha, qual caminho de biblioteca foi selecionado em runtime; o benchmark executado com sucesso é a confirmação funcional da renderização.

Próximo passo: inspecionar as dependências de EGL/GLES disponíveis no sistema e o mecanismo de resolução do carregador, sem alterar arquivos de configuração nem bibliotecas do ROCKNIX.

### Dependências diretas de EGL e GLESv2 — 2026-12-15

Comando executado:
`ldd /usr/lib/libEGL.so.1 /usr/lib/libGLESv2.so.2`

Ambas as bibliotecas resolvem as seguintes dependências no ROCKNIX:
- `libmali-hook.so.1`
- `libmali.so.1`
- `libc.so.6`
- `libdrm.so.2`
- `libpthread.so.0`
- `libdl.so.2`
- `libstdc++.so.6`
- `libm.so.6`
- `libgcc_s.so.1`
- carregador `ld-linux-aarch64.so.1`

Conclusão confirmada: EGL e GLESv2 são fornecidos pela pilha Mali ARM instalada no sistema, com dependência de `libmali` e `libmali-hook`. Isso é coerente com o benchmark reportando `GL_VENDOR=ARM`, `GL_RENDERER=Mali-G31` e GLES 3.2.

Diretriz: preservar e utilizar as bibliotecas gráficas do ROCKNIX; não empacotar versões substitutas de EGL/GLES/Mali no navegador sem justificativa técnica e teste controlado. O `ldd` confirma resolução das dependências diretas, não todas as bibliotecas carregadas dinamicamente nem compatibilidade completa de um motor web.

### Busca local por WebKit/WPE/Cog — 2026-12-15

Comando executado:
`find /usr/lib /usr/lib64 -maxdepth 3 \( -iname '*webkit*' -o -iname '*wpe*' -o -iname '*cog*' -o -iname '*javascriptcore*' \) 2>/dev/null`

Resultado enviado pelo usuário: nenhuma linha de caminho encontrada.

Interpretação limitada: não foram encontrados nomes correspondentes nos diretórios pesquisados (`/usr/lib` e `/usr/lib64`), até profundidade 3. Isso não prova ausência absoluta no sistema: os componentes podem estar em outros diretórios, em pacotes não instalados ou com nomes diferentes. Não há evidência, até agora, de WPE WebKit, Cog ou JavaScriptCore instalados nesses caminhos.

### Verificação de gerenciadores de pacotes (2026-12-15)

Comando executado no R36H:
```sh
command -v pacman apk opkg apt apt-get dnf rpm nix pkg
```
Resultado: nenhum caminho foi retornado para os comandos consultados. Isso confirma apenas que esses executáveis não estão disponíveis no `PATH` atual; não prova ausência de gerenciador interno, banco de pacotes ou ferramentas em diretórios não incluídos no `PATH`.

Consequência para o desenvolvimento: não presumir que seja possível instalar WebKit/WPE/Cog ou dependências via gerenciador de pacotes. Próxima etapa é identificar a distribuição e procurar metadados locais de pacotes sem modificar a raiz SquashFS somente leitura.

### Identificação da distribuição ROCKNIX (2026-12-15)

Comando executado no R36H:
```sh
cat /etc/os-release
```
Saída confirmada:
- `OS_NAME=ROCKNIX`
- `OS_VERSION=20261201`
- `OS_BUILD=official`
- `BUILD_BRANCH=next`
- `BUILD_ID=1f458414f03e0ae6ce946c742f1580d1421c93b`
- `BUILD_DATE=Tue Dec 1 22:06:44 UTC 2026`
- `HW_DEVICE=RK3326`
- `HW_ARCH=aarch64`
- `HW_CPU=Rockchip RK3326`
- `DISTRO_DEVICE=RK3326`
- `GIT_ORGANIZATION=ROCKNIX`, `GIT_REPO=distribution`

Interpretação: aparelho executa imagem oficial ROCKNIX 20261201, branch `next`, compilada para RK3326/aarch64. Não presumir comportamento de uma distribuição Linux convencional nem disponibilidade de gerenciador de pacotes. Investigar estrutura e metadados da imagem antes de decidir a distribuição do motor de navegador. Nenhuma instalação ou alteração de sistema foi feita.

### Inspeção de /etc (2026-12-15)

Executado `ls -la /etc`. O trecho de saída recebido mostra configurações típicas da imagem ROCKNIX e vários caminhos persistentes redirecionados para `/storage/.config` ou `/storage/.cache`, incluindo:
- `/etc/modprobe.d -> /storage/.config/modprobe.d`
- `/etc/modules-load.d -> /storage/.config/modules-load.d`
- `/etc/sysctl.d -> /storage/.config/sysctl.d`
- `/etc/tmpfiles.d -> /storage/.config/tmpfiles.d`
- `/etc/wireplumber -> /storage/.config/wireplumber`
- `/etc/machine-id -> /storage/.cache/systemd-machine-id`
- `/etc/shadow -> /storage/.cache/shadow`
- `/etc/timezone -> /storage/.cache/system_timezone`

Também aparecem `/etc/os-release`, `/etc/release` e diretórios de systemd, udev, Vulkan, mpv e Wayland/XDG. O trecho recebido é parcial (começa no meio da listagem), portanto não permite concluir que não existam outros arquivos relevantes ou metadados de pacotes em /etc.

Conclusão operacional: ROCKNIX usa uma camada de configuração persistente em /storage para vários componentes. Não modificar esses arquivos durante a investigação. Próxima inspeção será o conteúdo do arquivo /etc/release.

### Identificador interno de release (2026-12-15)

Comando executado:
```sh
cat /etc/release
```
Resultado exato: `RK3326.aarch64-20261201`.

Isso é consistente com `/etc/os-release`: imagem ROCKNIX para RK3326/aarch64, versão 20261201. A saída também confirma que o comando anterior de listagem de `/etc` continha caminhos de configuração persistente sob `/storage/.config` e `/storage/.cache`. Nenhuma alteração foi feita no dispositivo.

### Inventário de /var/lib (2026-12-15)

Comando executado:
```sh
ls -la /var/lib
```
Diretórios encontrados: `NetworkManager`, `dbus`, `private`, `samba` e `systemd`. Não apareceu diretório evidente de banco de pacotes nessa listagem.

Limite da conclusão: a listagem de `/var/lib` não prova que inexista inventário de pacotes em outros caminhos; apenas não identificou um banco convencional nesse diretório. Nenhuma alteração foi feita.

### Inventário de metadados de aplicativos — `/usr/share/metainfo` (2026-12-15)

**Resultado observado no R36H/ROCKNIX:**
- Diretório contém metadados de MangoHud, nvtop, mpv, ethtool, ScummVM e VLC.
- Não foram encontrados arquivos de metadados de WPE WebKit, WebKitGTK, Cog, Chromium ou Firefox nessa pasta.
- A listagem de `/usr/share` também não mostrou diretório óbvio desses mecanismos.
- Busca anterior em `/usr/lib` e `/usr/lib64` (profundidade máxima 3) não encontrou nomes correspondentes a WebKit, WPE, Cog ou JavaScriptCore.

**Interpretação / limite:** evidência adicional de que nenhum navegador desses está instalado como aplicativo registrado por metadados nesse diretório. Isso não prova ausência global de bibliotecas, executáveis ou componentes web em outros caminhos. Não instalar nem modificar componentes do sistema com base apenas nessa busca.

**Próximo passo:** continuar inventário somente de leitura para localizar executáveis e bibliotecas potencialmente relacionadas a mecanismos web; depois avaliar compatibilidade aarch64, dependências e execução a partir de `/storage`.

### Busca por executáveis e bibliotecas web — resultado em 2026-12-15

Comando executado pelo usuário: busca em `/usr/bin` e `/usr/lib`, profundidade máxima 4, por nomes contendo Chromium, Firefox, WebKit, WPE, Cog ou JavaScriptCore.

**Resultados observados:**
- `/usr/bin/wpexec`
- `/usr/lib/compat/libchromaprint.so.1`
- `/usr/lib/udev/hwdb.d/60-autosuspend-chromiumos.hwdb`
- `/usr/lib/vlc/plugins/video_chroma`

**Interpretação:**
- `wpexec` pertence ao ecossistema WirePlumber/PipeWire; não é WPE WebKit.
- `libchromaprint.so.1` é biblioteca de fingerprinting/identificação de áudio; não é Chromium.
- `chromiumos.hwdb` é um arquivo de regras de hardware, não um executável ou mecanismo Chromium.
- `video_chroma` é diretório de plugins de processamento de cor do VLC.
- Nenhum executável ou biblioteca de navegador correspondente aos padrões pesquisados foi localizado nesses caminhos e nessa profundidade.

**Limite:** a busca não cobre todo o filesystem, nomes sem esses padrões, pacotes externos nem componentes que ainda não estejam instalados. Não declarar ausência global definitiva.

**Inspeção adicional de `/usr/bin/wpexec` (2026-12-15):**
- `file /usr/bin/wpexec` identificou ELF 64-bit LSB, ARM aarch64, dinamicamente ligado, com interpretador `/lib/ld-linux-aarch64.so.1`.
- Isso confirma formato/arquitetura do executável, não suas funções por si só. Pelo nome e sua associação ao WirePlumber no sistema, não é tratado como mecanismo de navegador.

**Dependências de `wpexec` verificadas com `ldd` (2026-12-15):**
- Bibliotecas resolvidas incluem `libwireplumber-0.5.so.0`, `libpipewire-0.3.so.0`, `libglib-2.0.so.0`, `libgobject-2.0.so.0`, `libgio-2.0.so.0`, `libgmodule-2.0.so.0`, `libpcre2-8.so.0`, `libmount.so.1`, `libblkid.so.1`, `libz.so.1` e libc.
- Todas as dependências listadas foram resolvidas; nenhuma linha `not found` apareceu.
- Confirma a ligação do utilitário ao ecossistema WirePlumber/PipeWire; não é componente de navegador.
- Aviso de locale `C.UTF-8` persistiu no shell e não impediu o diagnóstico.

**Conclusão do diagnóstico de `wpexec`:** a inspeção combinada de formato ELF, arquitetura aarch64 e dependências dinâmicas (WirePlumber/PipeWire/GLib) confirma que o arquivo é utilitário do subsistema de áudio. Nenhuma evidência o associa a WPE WebKit ou a um navegador.

### Cache do linker: GTK e mecanismos web — 2026-12-15

Comando executado: `ldconfig -p | grep -Ei 'webkit|javascriptcore|wpe|gtk-3|gtk-4'`.

**Saída observada:**
- `libgtk-3.so.0` — AArch64, em `/usr/lib/libgtk-3.so.0`.
- `libgtk-3.so` — AArch64, em `/usr/lib/libgtk-3.so`.
- Nenhuma entrada correspondente a WebKit, JavaScriptCore, WPE ou GTK 4 foi exibida.

**Interpretação:** GTK 3 está instalado e registrado no linker. Pode ser útil para componentes de interface, mas não é um mecanismo de renderização HTML. A ausência dessas entradas no cache não prova, isoladamente, que não existam arquivos não registrados ou instalados em outros caminhos. Até aqui não há evidência de WebKit/WPE pronto para uso no ROCKNIX.

**Diretriz:** antes de escolher WPE/Cog ou WebKitGTK, inventariar dependências relacionadas (por exemplo libsoup, GDK, Cairo e Pango) e avaliar o caminho de distribuição ARM64 compatível com a base ROCKNIX. Não instalar nem substituir bibliotecas do sistema nesta fase.

### Dependências gráficas e HTTP — cache do linker (2026-12-15)

Comando: `ldconfig -p | grep -Ei 'libsoup|libgdk-3|libcairo|libpango|libjavascript|libwpe'`.

**Entradas observadas em AArch64:**
- GTK/GDK: `libgdk-3.so.0` e `libgdk-3.so`.
- Cairo: `libcairo.so.2`, `libcairo.so`, `libcairo-gobject.so.2`, `libcairo-script-interpreter.so.2`.
- Pango: `libpango-1.0.so.0`, `libpangoft2-1.0.so.0`, `libpangocairo-1.0.so.0`.
- Também há variantes 32-bit de algumas bibliotecas Pango/Cairo em `/usr/lib32`.

**Não apareceram no cache para os padrões pesquisados:** libsoup, JavaScriptCore e WPE.

**Interpretação:** a base gráfica GTK 3/GDK/Cairo/Pango está disponível para uma UI nativa. Não foi encontrada entrada de libsoup no cache; isso não prova ausência do arquivo no disco nem substitui inspeção direta. Essas bibliotecas de UI e desenho não fornecem por si só HTML/CSS/JavaScript; o mecanismo web continua sendo uma dependência separada e não identificada.

**Próximo passo:** procurar diretamente os arquivos de libsoup e os componentes associados em `/usr/lib`, sem instalar ou modificar o sistema.

### Busca física por libsoup e mecanismos web — 2026-12-15

Comando executado: busca em `/usr/lib` e `/usr/lib64`, profundidade máxima 4, pelos padrões `libsoup*`, `*javascriptcore*`, `*webkit*` e `libwpe*`.

**Resultado observado:** nenhuma saída; nenhum arquivo correspondente foi encontrado nesses caminhos e nessa profundidade.

**Conclusão limitada:** combina-se com o cache do linker sem entradas libsoup/WebKit/JavaScriptCore/WPE e com a busca anterior sem nomes WebKit/WPE/Cog. Até agora, não há evidência de mecanismo web ou dessas bibliotecas instalados nos locais examinados. Isso não é uma varredura global de todo o filesystem.

**Decisão de engenharia:** não tentar construir um navegador usando apenas GTK 3/GDK/Cairo/Pango; esses componentes não substituem o motor HTML/CSS/JavaScript. Próxima fase deve comparar uma distribuição ARM64 autocontida/portável de mecanismo web com a possibilidade de construir o pacote contra a base ROCKNIX, preservando o sistema raiz somente leitura.

### Pesquisa oficial: fluxo de compilação ROCKNIX para mecanismo web (2026-12-15)

Fontes oficiais consultadas:
- ROCKNIX Wiki — Build locally: https://rocknix.org/contribute/build/
- ROCKNIX Wiki — Packages / estrutura de `package.mk`: https://rocknix.org/contribute/packages/
- Repositório da distribuição: https://github.com/ROCKNIX/distribution

**Fatos documentados:**
- O ROCKNIX tem um sistema próprio de pacotes baseado em receitas `package.mk` dentro de `packages/`.
- A documentação identifica explicitamente o alvo `RK3326` e a arquitetura `aarch64`, com comando Docker `make docker-RK3326` ou build manual `make RK3326`.
- O fluxo oficial recomenda Docker e Ubuntu 22.04 como host.
- A documentação estima pelo menos 200 GB livres para construir uma imagem de um dispositivo e cerca de 10 horas para o primeiro build completo.
- Uma receita declara versão, SHA-256, licença, URL, arquitetura e dependências; o sistema possui estágios separados de host e target.
- A árvore de pacotes é o local recomendado para integrar software novo ao sistema, em vez de instalar manualmente no dispositivo.

**Decisão técnica para Fire4Nix:**
- Não compilar o mecanismo web no R36H: o sistema local tem apenas 43 GB livres em `/storage`, RAM total de aproximadamente 981 MiB e raiz SquashFS somente leitura.
- Investigar primeiro se existe receita WPE WebKit/Cog ou WebKitGTK já mantida na árvore oficial. A busca inicial de código por `wpewebkit cog webkitgtk` não retornou resultados; isso não substitui a inspeção completa da árvore de pacotes.
- Se não houver receita, avaliar uma receita própria no ambiente de build oficial RK3326, mas somente depois de mapear dependências, compatibilidade EGL/Wayland/Mali e custo de RAM.
- Não é necessário reconstruir a imagem ROCKNIX inteira como primeira tentativa: estudar o mecanismo de build de pacote individual e a possibilidade de empacotar os artefatos necessários para implantação isolada em `/storage/Fire4Nix`. A documentação descreve estágios de build/install de pacote, mas o procedimento exato de extração/instalação isolada ainda precisa ser validado.
- Não alterar a imagem do sistema nem abrir PR upstream nesta fase.

**Estado:** pesquisa documental confirmada; nenhuma compilação iniciada e nenhum motor web validado no R36H.

### Kernel e arquitetura confirmados no R36H — 2026-12-15

Saída de `uname -a`:
```
Linux RK3326 7.1.2 #1 SMP PREEMPT Tue Dec 1 20:43:45 UTC 2026 aarch64 GNU/Linux
```

**Confirmado:** kernel Linux 7.1.2, arquitetura AArch64/ARM64, build SMP PREEMPT, host RK3326. A data indicada na string do kernel é 1º de dezembro de 2026.

**Implicação:** qualquer engine/browser binário deve ser compatível com AArch64 e com a ABI/runtime do ROCKNIX (glibc 2.44 já observada). Não assumir que um binário Linux ARM64 genérico será compatível sem validar suas dependências e execução. Manter instalação em `/storage`; não modificar a raiz SquashFS somente leitura.

### Pesquisa upstream: WPE WebKit 2.54 e integração Wayland — 2026-12-15

Pesquisa na documentação oficial do projeto WPE WebKit:
- WPE WebKit 2.54.0 tornou estável e habilitada por padrão a API **WPEPlatform**. A documentação atual informa que a integração Wayland, DRM/KMS e headless é fornecida pelo próprio WPE WebKit; para novos projetos, não é necessário usar libwpe, WPEBackend-fdo ou Cog (componentes legados). Referências: https://wpewebkit.org/release/wpewebkit-2.54.0.html e https://wpewebkit.org/about/faq.html.
- A página oficial de desenvolvedores descreve WPE como o port WebKit para Linux embarcado, sem dependência obrigatória de toolkits de UI como GTK. Referência: https://wpewebkit.org/developers/.
- WPE WebKit 2.54.1 corrigiu a integração Wayland com libwayland-client 1.25 ou mais recente, entre outras correções. Referência: https://wpewebkit.org/release/wpewebkit-2.54.1.html.
- A série 2.52.6 teve correções de consumo de memória em páginas com fontes variáveis, mas usa geração anterior da API. Referência: https://wpewebkit.org/release/wpewebkit-2.52.6.html.

**Direção técnica provisória:** avaliar primeiro WPE WebKit 2.54.x com WPEPlatform Wayland e um launcher mínimo próprio, em vez de adotar Cog/libwpe legado. Essa direção combina com a sessão Sway/Wayland já confirmada e evita exigir GTK para o motor. Ainda não é uma escolha final: falta confirmar a versão de libwayland no ROCKNIX, dependências nativas, compatibilidade com Mali EGL/GLES e consumo de RAM no RK3326. Não há binário WPE pronto nem teste de navegador no aparelho até esta etapa.

## Diagnóstico adicional — Wayland (15/12/2026)

- `pkg-config --modversion wayland-client` não pôde ser executado: `pkg-config` não está disponível no PATH. Isso não indica ausência das bibliotecas Wayland.
- `strings /usr/lib/libwayland-client.so.0 | grep -m 5 -E 'WAYLAND_VERSION|1\\.[0-9]+\\.[0-9]+'` não retornou correspondências. Strings da biblioteca não forneceram uma versão identificável; resultado inconclusivo.
- A presença e o funcionamento do cliente Wayland continuam sustentados pelo benchmark `glmark2-es2-wayland` já executado com sucesso. A versão exata do protocolo/biblioteca ainda precisa ser identificada por outro método.

## Biblioteca Wayland — identificação pelo SONAME (15/12/2026)

- `/usr/lib/libwayland-client.so` aponta para `libwayland-client.so.0`, que aponta para `libwayland-client.so.0.26.0` (200.400 bytes).
- O sufixo `0.26.0` é consistente com a série Wayland 1.26.0; tratar como identificação provável da versão da biblioteca cliente, não como confirmação via metadados de pacote (`pkg-config` não está disponível).
- `/usr/include/wayland*` não retornou cabeçalhos. A listagem não encontrou headers Wayland no caminho padrão, o que pode impedir compilação nativa direta nesse sistema sem um SDK/sysroot de desenvolvimento.
- O runtime Wayland continua confirmado pelo `glmark2-es2-wayland` já executado. A versão do protocolo negociada com o compositor não foi medida.

## Inventário Wayland/EGL/GLES — R36H (15/12/2026)

- `/usr/lib/libwayland-client.so.0.26.0`, `libwayland-cursor.so.0.26.0`, `libwayland-server.so.0.26.0` e `libwayland-egl.so.1.26.0` estão presentes. A série 0.26.0 identifica as bibliotecas como Wayland 1.26.0.
- Links de desenvolvimento (`libwayland-client.so` etc.) existem, mas a busca por `/usr/include/wayland*` não encontrou cabeçalhos. `pkg-config` também não está disponível. Runtime instalado não equivale a SDK de compilação completo.
- EGL presente: `libEGL.so.1.1.0` (~130,7 KiB) e `libEGL_mesa.so.0.0.0` (~389,1 KiB). A presença simultânea não determina, por si só, qual implementação será carregada por um aplicativo; o benchmark anterior confirmou renderer ARM Mali-G31 em GLES.
- GLES presente: `libGLESv1_CM.so.1.2.0` e `libGLESv2.so.2.1.0` (ambas ~130,7 KiB). Os sufixos são versões de ABI/SONAME do arquivo, não a versão da especificação OpenGL ES. O benchmark `glmark2-es2-wayland` já confirmou OpenGL ES 3.2 funcional no caminho testado.
- `/usr/lib` contém bibliotecas Wayland cliente, cursor, servidor e EGL, além de EGL/GLES. Não foram instalados nem substituídos componentes do sistema.
- Próxima investigação: identificar diretórios de metadados pkg-config e possíveis arquivos `.pc`/headers disponíveis fora de `/usr/include`, sem instalar pacotes ou alterar a raiz SquashFS.

## Busca por SDK Wayland/EGL em /usr e /storage (15/12/2026)

- A busca `find /usr /storage -type f` pelos arquivos `wayland-client.h`, `wayland-egl.h`, `wayland-client.pc` e `egl.pc` retornou somente `/usr/lib32/pkgconfig/egl.pc` e `/usr/lib32/pkgconfig/wayland-client.pc`.
- Não foram encontrados, nos caminhos pesquisados, os cabeçalhos Wayland solicitados nem arquivos `.pc` correspondentes para AArch64. Os dois metadados encontrados estão no diretório `lib32`; não presumir que sirvam para compilar binários ARM64.
- Isso corrige a hipótese anterior de ausência total de arquivos `.pc`: existem metadados para a pilha de 32 bits, mas ainda não foi demonstrado um SDK de desenvolvimento AArch64.
- Próximo passo: ler os dois `.pc` e verificar a existência de `/usr/lib/pkgconfig` e outros diretórios de metadados, sem instalar ou modificar arquivos do sistema.

## Metadados pkg-config de 32 bits — Wayland/EGL (15/12/2026)

- Conteúdo de `/usr/lib32/pkgconfig/wayland-client.pc`: `Version: 1.26.0`, `libdir=/usr/lib32`, `includedir=/usr/include`, link `-lwayland-client -lm` e dependência privada `libffi`.
- Conteúdo de `/usr/lib32/pkgconfig/egl.pc`: `Version: 1.5`, `libdir=/usr/lib32`, `includedir=/usr/include`, link `-lEGL`.
- Os arquivos `.pc` encontrados descrevem bibliotecas de 32 bits (`/usr/lib32`), embora apontem para cabeçalhos em `/usr/include`. Isso não constitui metadado de linkagem AArch64.
- A versão declarada pelo arquivo Wayland confirma 1.26.0 para esse pacote de metadados. O arquivo EGL declara API EGL 1.5; isso não deve ser confundido com a versão da implementação EGL instalada.
- Ainda precisamos verificar quais cabeçalhos realmente existem em `/usr/include` e se há diretórios `pkgconfig` AArch64 adicionais. Nenhum arquivo foi alterado.

### Verificação de diretórios de desenvolvimento AArch64 (15/12/2026)

O conteúdo de `/usr/lib32/pkgconfig/wayland-client.pc` declara Wayland Client versão 1.26.0, com bibliotecas em `/usr/lib32`; `/usr/lib32/pkgconfig/egl.pc` declara EGL 1.5, também com bibliotecas em `/usr/lib32`. Ambos apontam os headers para `/usr/include`. Portanto, esses arquivos são metadados de desenvolvimento de 32 bits e não comprovam um SDK AArch64.

A consulta `ls -ld /usr/include /usr/include/EGL /usr/include/GLES* /usr/lib/pkgconfig /usr/lib64/pkgconfig /usr/share/pkgconfig 2>/dev/null` não retornou linhas. Como a consulta suprimiu erros, o resultado indica que nenhum dos caminhos consultados foi listado; não permite distinguir individualmente quais caminhos inexistem ou não puderam ser acessados.

Conclusão: até aqui, há runtime AArch64 funcional para Wayland e Mali EGL/GLES (comprovado pelo glmark2-es2-wayland), mas não foi localizado um conjunto de headers e metadados de desenvolvimento AArch64. Não instalar nem alterar componentes do sistema raiz; continuar a investigação somente leitura e planejar a compilação cruzada fora do aparelho.

### Verificação de compiladores e ferramentas de build locais (15/12/2026)

A consulta `command -v clang clang++ aarch64-linux-gnu-gcc aarch64-none-linux-gnu-gcc cmake meson ninja` não retornou caminhos. Portanto, nenhum desses executáveis foi encontrado no PATH do shell ROCKNIX durante a verificação.

Isso reforça que o aparelho não oferece, no ambiente atual, um toolchain local evidente para compilar o navegador. Não prova ausência absoluta de ferramentas em diretórios fora do PATH. A estratégia recomendada permanece compilar/empacotar fora do R36H para AArch64, validar ABI e dependências contra o runtime ROCKNIX e instalar os artefatos somente em `/storage`.

### Atualização da estratégia WPE WebKit — 15/12/2026

A documentação oficial consultada nesta data lista WPE WebKit **2.54.5** como versão estável mais recente (2.55.1 é desenvolvimento). A direção recomendada é WPEPlatform Wayland com launcher próprio mínimo, não Cog/libwpe/WPEBackend-fdo legados. O launcher pode usar o módulo `wpe-webkit-2.0`; WPEPlatform recebe eventos de entrada pela API `WPEView`, o que permite implementar atalhos e integração de controle. O backend Wayland requer compositor, já confirmado no R36H (Sway/Wayland). A biblioteca cliente Wayland 1.26.0 observada excede o mínimo 1.25 citado na correção do WPE 2.54.1, mas compatibilidade completa ainda precisa ser testada.

O caminho de build embarcado indicado oficialmente é meta-webkit/OpenEmbedded/Yocto. Como ROCKNIX usa seu próprio sistema de receitas, a integração direta ainda precisa ser estudada; não distribuir binários genéricos de outra distribuição sem validar ABI/dependências. Nenhum motor WPE foi compilado ou instalado. Detalhamento em `docs/WPE-ARM64-RESEARCH.md`.

Fontes: https://wpewebkit.org/about/get-wpe.html ; https://wpewebkit.org/about/faq.html ; https://wpewebkit.org/blog/2026-10-06-wpe-platform.html ; https://wpewebkit.org/release/wpewebkit-2.54.1.html.

### Build direcionado do ROCKNIX — evitar reconstrução integral

A documentação oficial confirma que o ROCKNIX permite construir e instalar pacotes individualmente por `scripts/build <pacote>` e `scripts/install <pacote>`, com `PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64`. Portanto, não precisamos começar com uma imagem completa RK3326 nem com build mundial. A melhor rota agora é preparar um host Linux com checkout compatível do ROCKNIX, adicionar uma receita experimental WPE 2.54.5 e compilar somente o pacote e as dependências necessárias, aproveitando o toolchain/sysroot exato da distribuição. A implantação isolada em `/storage/Fire4Nix` ainda terá de ser validada; não instalar arquivos no rootfs. Detalhes e plano em `docs/WPE-ARM64-RESEARCH.md`.

Fontes: https://rocknix.org/contribute/build/ ; https://rocknix.org/contribute/packages/ ; https://github.com/ROCKNIX/distribution/blob/next/Makefile.

### Auditoria de dependências do WPE

A inspeção preliminar do CMake upstream e das receitas ROCKNIX encontrou dependências de sistema significativas para WPE: GLib, HarfBuzz com ICU, ICU, JPEG/PNG, SQLite, zlib, WebP, libepoxy, libsoup 3, libxkbcommon e libxml2, além de TLS e componentes condicionais. ROCKNIX já mantém receitas para várias delas, mas HarfBuzz padrão está sem ICU e a busca não localizou libsoup3. A receita WebP está sob `projects/ROCKNIX`. Portanto, o WPE exigirá um grafo de dependências e bundle bem maior que um único executável. A lista ainda precisa ser comparada ao tag exato 2.54.5 antes de criar receita. Não houve build. Detalhes em `docs/WPE-ARM64-RESEARCH.md`.

Fonte técnica: https://github.com/WebKit/WebKit/blob/main/Source/cmake/OptionsWPE.cmake

### WPE 2.54.5 — dependências confirmadas no tag exato

A leitura de `OptionsWPE.cmake` no tag `wpewebkit-2.54.5` confirmou dependências obrigatórias como GLib, HarfBuzz+ICU, ICU, JPEG/PNG, SQLite, WebP, libepoxy, libgcrypt/libtasn1, libsoup3, libxkbcommon, libxml2, zlib e FreeType. O CMake também ativa várias opções opcionais por padrão (ATK, Flite, AVIF, LCMS, JPEG XL, XSLT, Enchant, introspecção/documentação e outras), que precisam ser reduzidas de forma controlada para o primeiro pacote. Wayland requer versão 1.20+ e wayland-protocols 1.24+. O bloqueio mais claro no ROCKNIX é libsoup3 ainda não localizada; HarfBuzz precisa da variante ICU. A matriz completa está em `docs/WPE-ARM64-RESEARCH.md`.

Fonte exata: https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/cmake/OptionsWPE.cmake

### Bloqueio libsoup3/glib-networking identificado

A busca adicional na branch `next` do ROCKNIX não localizou receitas com os nomes `libsoup3`, `glib-networking` ou `libmanette`. Foram localizadas receitas de nghttp2, libxml2, SQLite, wayland-protocols e libepoxy, entre outras. libsoup3 depende de componentes de rede como glib-networking, libpsl e nghttp2; por isso, não basta adicionar apenas uma receita libsoup. A próxima tarefa é verificar quais dependências já são exportadas pelo sysroot ROCKNIX e criar somente as receitas ausentes. Não houve build nem alteração no firmware. Detalhes em `docs/WPE-ARM64-RESEARCH.md`.

Fontes: https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/cmake/OptionsWPE.cmake ; https://www.linuxfromscratch.org/blfs/view/git/basicnet/libsoup3.html.

### Receitas ROCKNIX auditadas: reaproveitamento parcial

Leitura dos package.mk reais encontrou nghttp2 1.70.0, SQLite 3.53.4, libxml2 2.15.3, libxslt 1.1.45, wayland-protocols 1.49, libepoxy 1.5.10, ATK 2.38.0 e OpenSSL 3.6.3. Atenção: a receita curl desliga libpsl; GnuTLS embute libtasn1 em vez de garantir biblioteca de desenvolvimento separada; glib-networking não foi localizado. Portanto, WPE ainda precisa resolver libsoup3, glib-networking, libpsl e possivelmente libtasn1. A existência de uma receita não prova que os headers, arquivos .pc e bibliotecas necessários estejam no sysroot. Nenhuma compilação foi iniciada. Detalhes em docs/WPE-ARM64-RESEARCH.md.

### Tarball WPE fixado para a futura compilação

WPE WebKit 2.54.5 (release de 14/12/2026): arquivo oficial wpewebkit-2.54.5.tar.xz, 47,3 MiB. SHA-256 oficial: f9b8bad19d2873a5a433b2d69877319ad1d910cb10fce7d35e2ae8ac42f6f77c. Validar o arquivo no host antes de compilar. O tarball contém o código-fonte, não as dependências. Fonte: https://wpewebkit.org/release/wpewebkit-2.54.5.html.

### Correção: dependências do WPE WebKit 2.54.5 no tag exato

A conferência direta do `OptionsWPE.cmake` no tag `wpewebkit-2.54.5` confirmou `LibGcrypt >=1.7.0`, `Tasn1` e `Soup3 >=3.0.0` como dependências obrigatórias. Esse tag não contém a opção `USE_OPENSSL`/detecção OpenSSL que aparece no código mais recente; não aplicar a configuração da branch principal ao release 2.54.5. ROCKNIX já tem receitas para libgcrypt 1.12.2 e libgpg-error 1.61, mas a disponibilidade dos artefatos de desenvolvimento no sysroot ainda precisa ser verificada. GnuTLS usa libtasn1 embutida, o que não garante uma instalação standalone compatível com `find_package(Tasn1 REQUIRED)`.

A busca na branch ROCKNIX `next` não encontrou receitas para libsoup3 ou glib-networking. Para libpsl, as receitas encontradas explicitamente desativam essa integração (curl: `CURL_USE_LIBPSL=OFF`; NetworkManager: `libpsl=false`). Assim, libsoup3, glib-networking, libpsl e libtasn1 continuam como lacunas de receita/SDK até prova de artefatos no sysroot. nghttp2 1.70.0 e libxml2 2.15.3 têm receitas existentes, mas ainda precisam ser validados quanto a headers, .pc/config CMake e linkagem AArch64. Nenhuma receita foi criada e nenhum build foi executado.

Detalhes, versões e referências em `docs/WPE-ARM64-RESEARCH.md`.

### Critérios reais de detecção CMake para as dependências criptográficas e libsoup

A leitura dos módulos `FindLibGcrypt.cmake`, `FindTasn1.cmake` e `FindSoup3.cmake` no tag WPE 2.54.5 refinou a auditoria: LibGcrypt requer headers e bibliotecas tanto de libgcrypt quanto de libgpg-error, além de `libgcrypt-config` ou pkg-config; Tasn1 requer uma biblioteca independente `libtasn1`; Soup3 precisa da biblioteca `libsoup-3.0` e do header `libsoup/soup.h` (o .pc é preferido para versão, mas o CMake tem fallback). A receita ROCKNIX de libgpg-error ser estática não é automaticamente um problema, mas exige verificar `gpg-error.h` e `libgpg-error.a` no sysroot. A receita GnuTLS com libtasn1 embutida continua sem garantir a biblioteca independente exigida. Não houve build.

### Dependências de rede: versões candidatas e redução do grafo

A análise dos Meson upstream encontrou candidatos para fechar o conjunto de rede: libsoup 3.8.2 (SHA-256 oficial `9e15633566bf262f052a7cd5b873538df83477b966ac5c7ca9705b2d0bad9570`), glib-networking 2.90.1 (SHA-256 oficial `ea95636590098355a05e3027579dba1a9a950b05e456b2488ea03d82e4b6c18a`), libpsl 0.23.3 e libtasn1 4.21.0. ROCKNIX tem GLib 2.89.3, GnuTLS 3.8.13, ICU 78.3, libidn2 2.3.8, nghttp2 1.70.0, SQLite e zlib como receitas candidatas existentes. libpsl pode ser configurado com ICU para evitar nova dependência libunistring. glib-networking pode usar GnuTLS e desativar integrações de proxy não necessárias. libsoup permite desativar Brotli/Zstd e recursos de teste/docs, mas TLS precisa permanecer funcional; se o teste de TLS do Meson for pulado durante cross-build, o módulo GIO TLS deve ser incluído no bundle e validado por HTTPS real. Nenhuma receita ou compilação foi criada. A matriz e as opções ainda não testadas estão em `docs/WPE-ARM64-RESEARCH.md`.

### Auditoria do cross-build ROCKNIX

O código de `scripts/build` e `config/functions` confirma que ROCKNIX compila pacotes individualmente, resolve `PKG_DEPENDS_TARGET` recursivamente e gera cross-file Meson com sysroot e pkg-config restritos ao alvo. O pacote deve ser integrado na árvore ROCKNIX (pacotes globais ou overrides locais), não construído contra bibliotecas do host. O cross-file também define o caminho de `libgcrypt-config`.

Receitas verificadas: GLib 2.89.3, GnuTLS 3.8.13, ICU 78.3, libidn2 2.3.8, nghttp2 1.70.0, libxml2 2.15.3, SQLite 3.53.4, libgcrypt 1.12.2 e libgpg-error 1.61. Elas são candidatas de reutilização; headers, bibliotecas e arquivos .pc ainda precisam ser confirmados no sysroot ARM64. GnuTLS usa libtasn1 e libunistring embutidos, o que não atende automaticamente os detectores independentes do WPE/libpsl. libsoup 3.8.2 precisa de GLib, nghttp2, SQLite, libpsl e zlib; libxml2 é requisito explícito do WPE, mas não foi encontrado como requisito direto do Meson libsoup 3.8.2.

Próximo passo: fechar e compilar receitas standalone de libtasn1, libpsl (ICU se os artefatos target forem confirmados), glib-networking (GnuTLS) e libsoup; depois WPE 2.54.5. Essas receitas ainda não foram compiladas nem o dispositivo alterado. O toolchain base foi construído desde então, conforme o estado registrado abaixo.

### Checksums fixados para as receitas de rede

Fontes candidatas e SHA-256 oficiais/verificados:
- libtasn1 4.21.0: `1d8a444a223cc5464240777346e125de51d8e6abf0b8bac742ac84609167dc87`
- libpsl 0.23.3: `93941f85a1e7bd593fa94f299233cb5dfc91cd144fd9a78a6ceb75001c5b03be`
- glib-networking 2.90.1: `ea95636590098355a05e3027579dba1a9a950b05e456b2488ea03d82e4b6c18a`
- libsoup 3.8.2: `9e15633566bf262f052a7cd5b873538df83477b966ac5c7ca9705b2d0bad9570`

libsoup 3.8.2 é o `LATEST-IS` no GNOME em 13/12/2026. glib-networking 2.90.1 inclui correções de segurança no backend GnuTLS e deve ser mantida como candidata atual. Links e detalhes de verificação em `docs/WPE-ARM64-RESEARCH.md`. Os checksums ainda precisam ser confirmados no download efetivo do host de build.

### Receitas experimentais e verificador de sysroot

Foram adicionados ao Fire4Nix quatro rascunhos `package.mk` (libtasn1 4.21.0, libpsl 0.23.3, glib-networking 2.90.1 e libsoup 3.8.2) em `packaging/rocknix/packages/`, além de `packaging/rocknix/check-wpe-sysroot.sh` para inventariar headers, bibliotecas e metadados do sysroot. Esses arquivos ainda não foram testados pelo build system ROCKNIX; são overlays experimentais para copiar para o checkout ROCKNIX em host Linux. A opção de libsoup `tls_check=false` pula somente o teste de execução durante cross-build; TLS continua obrigatório em runtime por meio do módulo GIO GnuTLS. Nenhuma dessas receitas foi compilada e nada foi instalado no aparelho. Detalhes em `packaging/rocknix/README.md` e `docs/WPE-ARM64-RESEARCH.md`.

### WPE WebKit 2.54.5: receita inicial e sandbox

Foi criada a receita experimental `packaging/rocknix/packages/wpewebkit/package.mk`. Ela usa WPEPlatform Wayland, mantém GPU process/GBM/Mali e Bubblewrap sandbox, desliga o backend DRM/headless e a API legacy/Cog. O sandbox fica habilitado e usa caminhos absolutos para `/storage/Fire4Nix/bin/bwrap` e `/storage/Fire4Nix/bin/xdg-dbus-proxy`; libseccomp precisa ser exportado ao sysroot.

O primeiro marco desliga GStreamer, vídeo, WebAudio, WebRTC e codecs de mídia para reduzir o grafo e evitar a receita padrão de gst-plugins-base do ROCKNIX, que desativa componentes que WPE exigiria. Assim, o primeiro navegador terá HTML/CSS/JavaScript, imagens, navegação e input, mas ainda sem áudio/vídeo. A mídia será ativada depois.

Foram adicionados overrides locais (sem alterar receitas globais) para ICU, HarfBuzz ICU, libseccomp e wayland-protocols, pois as receitas globais usam `PKG_BUILD_FLAGS=-sysroot` e não exportam SDK ao sysroot. A receita WPE, os overrides e o script de sysroot continuam não testados em build real. Nenhuma instalação foi feita no R36H.

### Host build tools

The WPE recipe uses CMake/Ninja/Python3/Bison/Flex host tools; ROCKNIX's official build container already includes Perl and gperf. `USE_SYSTEM_UNIFDEF=OFF` avoids depending on a system `unifdef` executable, which is not installed by the stock ROCKNIX Dockerfile. This configuration still requires validation by an actual cross-build.

### Aplicação segura do overlay ROCKNIX

Foi criado `packaging/rocknix/apply-overlay.sh`: recebe o caminho de um checkout ROCKNIX no host, copia as cinco receitas e quatro overrides para os destinos corretos e **recusa sobrescrever qualquer arquivo existente**. É uma preparação local do checkout, não um build nem instalação no dispositivo.

### Launcher mínimo WPEPlatform

Foi criado `packaging/rocknix/launcher/fire4nix-launcher.c` com Makefile e receita ROCKNIX `packages/fire4nix-launcher/package.mk`. O programa abre uma `WebKitWebView` no display Wayland, carrega a URI recebida na linha de comando (ou `https://wpewebkit.org/`) e fecha com a janela/sinais. É apenas um teste de integração do engine, sem barra de endereço ou abas. Ainda não foi compilado ou executado.

### Runtime relocável do WPE

O código do WPE WebKit 2.54.5 só usa `WEBKIT_EXEC_PATH` para localizar subprocessos quando `DEVELOPER_MODE` está habilitado. Como a receita Fire4Nix usa `DEVELOPER_MODE=OFF`, o caminho de produção é compilado em `PKGLIBEXECDIR`; ele precisa coincidir com `LIBEXEC_INSTALL_DIR` e com o local de instalação do bundle. A configuração Fire4Nix reserva `/storage/Fire4Nix/libexec` para `WPEWebProcess`, `WPENetworkProcess` e `WPEGPUProcess`. O wrapper `packaging/rocknix/launcher/fire4nix-browser.sh` seleciona Wayland, acrescenta o caminho de módulos GIO, configura bibliotecas e diretórios XDG persistentes. Ele não comprova que o backend TLS foi empacotado nem selecionado. O deploy deverá copiar os subprocessos e módulo TLS para esses caminhos, sem substituir as bibliotecas Mali/EGL/GLES/GBM/Wayland do ROCKNIX.

O launcher usa os módulos pkg-config `wpe-webkit-2.0`, `wpe-platform-2.0` e `gio-unix-2.0`: o primeiro expõe o `WebKitWebView`, o segundo os headers/símbolos WPEPlatform e o terceiro `g_unix_signal_add()`. O wrapper `fire4nix-browser` configura o caminho de módulos GIO, bibliotecas e diretórios persistentes. O launcher e o wrapper não definem `WEBKIT_EXEC_PATH`; em produção, os subprocessos vêm de `LIBEXEC_INSTALL_DIR`/`PKGLIBEXECDIR`. TLS só estará disponível quando o módulo GnuTLS for instalado no `giomoduledir` e também copiado para `/storage/Fire4Nix/lib/gio/modules`.

### Launcher WPE atualizado

O código atual força `WPE_PLATFORM=wayland`, cria `WebKitWebView` sem backend manual para deixar WPEPlatform selecionar o display Wayland, obtém `WPEView`, solicita fullscreen e trata o sinal `closed`/SIGINT/SIGTERM. A versão intermediária com `wpe_display_get_default()` foi removida.

### Verificação de integridade das fontes

Os SHA-256 de libtasn1 4.21.0 e libpsl 0.23.3 foram confirmados contra os anúncios/índices de release; a licença de libpsl agora declara MIT e BSD-3-Clause. A receita libtasn1 usa opções Autotools existentes na versão 4.21.0.

### Compilação cruzada automatizada pelo GitHub Actions — 15/12/2026

Foi adicionado `.github/workflows/rocknix-wpe-build.yml` à branch de trabalho. O workflow clona ROCKNIX `next`, registra o SHA da revisão, aplica o overlay Fire4Nix e tenta construir o pacote selecionado no ambiente oficial `ghcr.io/rocknix/rocknix-build:latest`, usando `PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64`. O alvo padrão é `fire4nix-launcher`, que resolve recursivamente WPE WebKit e suas dependências. Não executa build de imagem completa nem instala no console.

O runner é limpo e precisa apresentar pelo menos 35 GiB livres antes do início da compilação; o job tem limite de seis horas. Esse gate é apenas uma proteção mínima: não garante espaço, memória ou tempo suficientes para todo o grafo de dependências. Se o runner não suportar a carga, usar o Codespace ou host Linux com armazenamento maior. A documentação ROCKNIX recomenda 200 GB para build completo de dispositivo; a automação tenta somente o pacote e suas dependências.

O resultado e o log serão publicados como artefato se o build terminar com sucesso. **Estado no momento deste registro:** workflow criado; execução e compilação ainda não confirmadas. Nenhum pacote foi instalado no R36H.

**Resultado da primeira tentativa do Actions:** execução `49483733067` terminou com `failure`; a consulta da API retornou zero jobs. Portanto, o runner não chegou a executar o clone, o overlay, o Docker ou a compilação. A causa exata ainda não foi exposta pelos endpoints de jobs/logs disponíveis; não classificar como erro de código nem como falta de espaço. Não houve compilação nem artefato. Próxima ação: corrigir/validar o disparo do workflow antes de tentar outra execução.

## Auditoria upstream WPE WebKit 2.54.5 — opções CMake e runtime

As opções abaixo foram confirmadas nos arquivos CMake do tag upstream `wpewebkit-2.54.5`. O WPE WebKit usa CMake; as opções Meson das dependências não configuram o próprio WebKit.

### Opções CMake confirmadas no tag wpewebkit-2.54.5

```cmake
-DPORT=WPE
-DDEVELOPER_MODE=OFF
-DENABLE_WPE_PLATFORM=ON
-DENABLE_WPE_PLATFORM_WAYLAND=ON
-DENABLE_WPE_PLATFORM_DRM=OFF
-DENABLE_WPE_PLATFORM_HEADLESS=OFF
-DENABLE_WPE_LEGACY_API=OFF
-DENABLE_WPE_QT_API=OFF
-DENABLE_GPU_PROCESS=ON
-DUSE_GBM=ON
-DUSE_LIBDRM=ON
-DUSE_VULKAN=OFF
-DENABLE_BUBBLEWRAP_SANDBOX=ON
-DBWRAP_EXECUTABLE=/storage/Fire4Nix/bin/bwrap
-DDBUS_PROXY_EXECUTABLE=/storage/Fire4Nix/bin/xdg-dbus-proxy
-DLIBEXEC_INSTALL_DIR=/storage/Fire4Nix/libexec
```

`ENABLE_GPU_PROCESS` depende de GBM, e GBM depende de libdrm. `USE_EGL` não foi confirmado como opção válida do WPE WebKit 2.54.5; não adicioná-la presumindo que controla EGL. Wayland, GBM e libdrm são opções/dependências distintas. Nenhuma delas seleciona, por si só, o driver Mali: EGL/GLES e Mali são fornecidos pelo runtime ROCKNIX e precisam ser validados no aparelho.

### Correção crítica sobre subprocessos

No tag 2.54.5, os nomes dos processos WPE são:

- `WPEWebProcess`
- `WPENetworkProcess`
- `WPEGPUProcess` (quando `ENABLE_GPU_PROCESS=ON`)

`Source/WebKit/Shared/glib/ProcessExecutablePathGLib.cpp` consulta `WEBKIT_EXEC_PATH` somente dentro de `ENABLE_DEVELOPER_MODE`. Com `DEVELOPER_MODE=OFF`, o WebKit procura os processos no caminho `PKGLIBEXECDIR`, definido durante a compilação a partir de `LIBEXEC_INSTALL_DIR`. O CMake instala os executáveis Web, Network e GPU nesse diretório.

Consequência: definir `WEBKIT_EXEC_PATH=/storage/Fire4Nix/libexec` apenas no wrapper não redireciona subprocessos em produção. `LIBEXEC_INSTALL_DIR`, o caminho compilado em `PKGLIBEXECDIR` e o destino de instalação precisam coincidir. `WEBKIT_EXEC_PATH` não deve ser documentada como mecanismo de relocação para esse perfil de produção.

### Sandbox e ambiente de runtime

`ENABLE_BUBBLEWRAP_SANDBOX` é habilitada por padrão no Linux e requer libseccomp. Em cross-compiling, `BWRAP_EXECUTABLE` e `DBUS_PROXY_EXECUTABLE` devem ser fornecidos como caminhos absolutos de runtime; ambos são caminhos de configuração CMake compilados no WebKit, não variáveis de ambiente. O caminho configurado deve existir no aparelho e conter o executável correspondente.

`WPE_PLATFORM=wayland` seleciona a plataforma Wayland do WPEPlatform. `GIO_EXTRA_MODULES` e `GIO_USE_TLS` são variáveis do GLib/GIO, não do WebKit: podem disponibilizar e selecionar o backend TLS GIO para os processos, mas a inclusão do módulo GnuTLS e a validação de certificados ainda precisam ser comprovadas em runtime. Não desabilitar TLS nem o sandbox para contornar falhas de configuração.

### Requisitos mínimos confirmados

O CMake do tag exige GLib 2.70.0 com `GioUnix`, `Thread` e `Module`; HarfBuzz 2.7.4 com ICU; ICU 70.1 (`data`, `i18n`, `uc`); e FreeType 2.9.0. Wayland requer 1.20 e wayland-protocols 1.24. FreeType é obrigatório mesmo quando WOFF2 externo está desativado.

Fontes upstream:

- [`Source/cmake/OptionsWPE.cmake`](https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/cmake/OptionsWPE.cmake)
- [`Source/cmake/BubblewrapSandboxChecks.cmake`](https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/cmake/BubblewrapSandboxChecks.cmake)
- [`Source/WebKit/Shared/glib/ProcessExecutablePathGLib.cpp`](https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/WebKit/Shared/glib/ProcessExecutablePathGLib.cpp)
- [`Source/WebKit/CMakeLists.txt`](https://github.com/WebKit/WebKit/blob/wpewebkit-2.54.5/Source/WebKit/CMakeLists.txt)

Esta auditoria confirma opções e caminhos no código-fonte, não uma compilação ou execução funcional no R36H. A integração ainda precisa validar o caminho de instalação efetivo, o bundle TLS, sandbox, EGL/GBM/Mali e a navegação HTTPS no hardware.

## Estado da recuperação do build ROCKNIX — 2026-12-15

O container `ecstatic_ptolemy` (`ghcr.io/rocknix/rocknix-build:latest`) está ativo. O processo persistente do host é `make docker-shell`; dentro do container foram observados somente shells Bash, sem `scripts/build`, `make`, GCC, Ninja ou CMake compilando. Não o encerre.

O stamp `build.ROCKNIX-RK3326.aarch64/.stamps/toolchain/build_target` existe (10:21 UTC). O wrapper `aarch64-rocknix-linux-gnu-gcc` responde como GCC 16.2.0 para `aarch64-rocknix-linux-gnu`; assembler e linker Binutils também estão disponíveis. O sysroot inclui headers e libc da glibc. OpenSSL 3.6.3 tem somente o stamp `openssl/build_host`, isto é, ferramenta host, não biblioteca target. `config.log` está disponível para GCC, GCC bootstrap e Binutils; não foi encontrado erro de configuração nesses logs nas buscas realizadas.

O sysroot **ainda não está pronto para WPE**: não foram encontrados `glib-2.0.pc`, `freetype2.pc`, headers EGL/GBM/libdrm, entre outros artefatos de dependências WPE. A auditoria mais recente confirmou 1,1 GiB livres no volume de 32 GiB; o workflow exige pelo menos 35 GiB livres antes de qualquer cross-build direcionado. Portanto, não inicie ainda os comandos da sequência incremental em `packaging/rocknix/README.md`. Não há evidência de build dos pacotes Fire4Nix nem teste no R36H. As correções declaram FreeType e compilam o caminho de libexec, além de alinhar o stage do launcher a `/storage/Fire4Nix/bin`; elas não completam o bundle de bibliotecas, GIO TLS, Bubblewrap ou `xdg-dbus-proxy`.

O volume atual tem apenas 1,1 GiB livres, abaixo da barreira mínima de 35 GiB do workflow; não iniciar build até aumentar o espaço disponível. Depois disso, a sequência manual documentada começa pelo primeiro pacote Fire4Nix:

```sh
cd /workspaces/rocknix-distribution
PROJECT=ROCKNIX DEVICE=RK3326 ARCH=aarch64 ./scripts/build libtasn1
```

O comando não foi executado nesta revisão. A sequência incremental completa, gates de cada pacote e verificações AArch64 estão em `packaging/rocknix/README.md`. Stamps existentes da toolchain devem ser reaproveitados sem `make clean`. Não execute `make docker-RK3326` nem instale pacotes no dispositivo antes de revisar o bundle. Os testes de shell e validações estáticas não demonstram funcionamento no R36H; isso requer testes reais de Wayland/EGL/Mali, sandbox, TLS/HTTPS e processos WPE no aparelho.
