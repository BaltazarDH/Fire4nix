# F4N-07O — teclado nativo opcional: candidato para bancada

Base verificada: `6d29718b3b3fce60fb2eb3b9ffd80cd5e69507646da596c6ec8aab9c900a8192` (F4N-07N). O runtime e o adaptador de endereços anteriores estavam isolados; o launcher não os chamava, CMake não gerava os protocolos necessários.

## O que mudou

- `native/wpe/keyboard_session.c/.h`: proprietário do endereço editado, runtime, conexão Wayland separada do backend WPE, registry assíncrono com prazo de 3 s, timer GLib para dispatch não bloqueante e reabertura manual com SIGUSR1 (somente no processo nativo experimental). Detecta compositor, shm e layer-shell; falha desativa teclado, não navegador. Seleciona **explicitamente** um nó `/dev/input/eventN` validado, não adivinha ou toma o controle de outros dispositivos. Não usa EVIOCGRAB. Fecha painel ao perder dispositivo. Buffers duplos com resize apenas de buffer liberado, memfd anônimo e limite de 1920×480; nenhum reuso de backing store ainda ocupado. Destrói todos os recursos ao terminar. Endereço local, PT-BR/UTF-8, feedback no topo do painel; Confirmar só fecha com retorno de sucesso do sink.
- `native/wpe/main.c` e CMake: integração candidata guardada pela opção **OFF por padrão** `FIRE4NIX_NATIVE_KEYBOARD`. O build experimental requer Cairo, Wayland client, scanner host, XML de layer-shell e xdg-shell reais. Nenhum código do teclado entra no binário default.
- `scripts/build-wpe-arm64.sh`: permite opção explícita e arquivos de protocolo locais; default OFF mesmo em diretório de build reaproveitado.
- `scripts/fire4nix-session.sh`: somente modo wpe-portable + GAMEPAD=0. Recusa se gptokeyb ativo ou se não puder consultar. Não encerra processos externos.
- `native/keyboard/address_buffer.h`: edição bounded UTF-8 testável sem WPE.

## Provas executadas (host x86_64, C/Linux; não gráficos)

```sh
sh tests/test_native_keyboard_core.sh
sh tests/test_launcher.sh
git diff --check
```

Resultados observados:
- navegação existente compilada com `cc -std=c11 -Wall -Wextra -Werror`, exit 0;
- PASS address capacity/UTF-8/device and evdev repeat/drop/disconnect (struct input_event via pipe real, não gamepad físico);
- PASS native-route conflict and diagnostic guards (helper simulado);
- PASS: Flatpak access, kiosk toggle, gamepad lifecycle, opt-out and signal cleanup (smoke test simulado existente);
- shell syntax e git diff --check sem erro.

**Limite real:** host não possui `cmake`, `wayland-scanner`, headers/pkg-config WPE WebKit, Cairo, GLib ou Wayland client, nem compilador aarch64. As bibliotecas runtime x86_64 Cairo/GLib/Wayland, isoladamente, não são SDK. Portanto `keyboard_session.c` / WPE 2.54 e protocolos gerados **não compilaram nesta rodada por falta de SDK**, não se afirma funcionamento da interface, Vulkan/Mali, R36H, nem validação de latência/memória. Nenhum pacote foi instalado e nenhum aparelho foi acessado.

## Continuar — F4N-07P, sem criar outro módulo

1. Obter SDK ROCKNIX ARM64 real com WPEPlatform/Wayland WPE WebKit >=2.54, Cairo/Wayland headers e scanner **host**, XML upstream de wlr-layer-shell (wlroots) e xdg-shell (wayland-protocols).
2. Executar os testes host acima. Validar primeiro o build WPE **OFF** e depois o mesmo build ON, cada qual em diretório separado. Exemplo (substituir caminhos pelos da bancada, sem alterar rootfs):

```sh
FIRE4NIX_SYSROOT=/caminho/sdk/sysroot \
FIRE4NIX_CC=/caminho/aarch64-rocknix-linux-gnu-gcc \
FIRE4NIX_BUILD_DIR=/caminho/build-f4n07o \
FIRE4NIX_NATIVE_KEYBOARD=1 \
FIRE4NIX_LAYER_SHELL_XML=/caminho/wlr-layer-shell-unstable-v1.xml \
FIRE4NIX_XDG_SHELL_XML=/caminho/xdg-shell.xml \
sh scripts/build-wpe-arm64.sh
```

3. Somente depois de compilar e validar dependências, testar em compositor autorizado com layer-shell, primeiro sem dispositivo, depois selecionar o nó correto por diagnóstico. Verificar fechamento/reabertura, UTF-8 e barra de endereço, dois buffers/redimensionamento, desligamento e fallback. Não usar exclusividade enquanto o gptokeyb do sistema estiver ativo. Exemplo de teste **ainda não executado**:

```sh
FIRE4NIX_ENGINE=wpe-portable FIRE4NIX_GAMEPAD=0 \
FIRE4NIX_NATIVE_KEYBOARD_DEVICE=/dev/input/eventN \
sh Fire4Nix.sh https://example.org
```

Trocar eventN pelo nó numérico verificado; não executar cegamente. Para reabrir, enviar SIGUSR1 ao PID real do processo `fire4nix-wpe` experimental, não a gptokeyb ou a outro processo. Entrada de formulários de páginas segue fora do escopo, sem injeção JS.

4. O workflow `rocknix-wpe-build.yml` atual aponta para `packaging/rocknix/` ausente da main nesta base (overlay e scripts não presentes); não disparar CI pesado nem alegar cross-build até recuperar/verificar esses arquivos e o toolchain. Resolvido o gate, condicionar F4N-08 à validação física e medições; não instalar nada no R36H antes da autorização do proprietário.
