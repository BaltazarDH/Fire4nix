# Matriz ROCKNIX

Auditoria do código-fonte upstream ROCKNIX/distribution, branch next, consultada em 14/12/2026.

| Componente | Evidência no repositório | Conclusão |
|---|---|---|
| Chromium | Add-on Flatpak declara aarch64 x86_64 | Candidato para ARM64, não prova instalação na imagem RK3326 |
| Brave | Add-on Flatpak declara aarch64 x86_64 | Candidato para ARM64, não prova instalação na imagem |
| Chrome | Add-on Flatpak declara somente x86_64 | Não usar como opção ARM64 |
| Firefox | Add-on Flatpak declara aarch64 x86_64 | Candidato para ARM64 |
| Flatpak | Add-ons dependem de tools.flatpak | Verificar disponibilidade efetiva no aparelho |
| Bubblewrap | Receita 0.11.2 | Dependência de sandbox Flatpak; não presumir runtime |
| libseccomp | Receita 2.6.1 | Disponibilidade no build tree, não prova no rootfs |
| xdg-dbus-proxy | Receita 0.1.7 | Dependência Flatpak; validar no dispositivo |
| SoC/GPU R36S | ROCKNIX Wiki identifica RK3326 + Mali-G31 | Hardware-alvo confirmado para R36S/R35S; clones podem variar |
| Compositor | ROCKNIX Wiki identifica Sway | Wayland é a primeira rota a investigar; confirmar socket ativo |
| GPU userspace | Wiki declara libmali (GLES 3.2) e Panfrost (GL 3.1 / GLES 3.1) | São caminhos alternativos do stack; não presumir qual está carregado |
| EGL / OpenGL ES | Ambos os stacks gráficos citados expõem GLES | EGL vendor/renderer/version precisam ser medidos no aparelho |
| Vulkan | Release 20261202 menciona correção Vulkan para RK3326 | Não assumir disponível/estável; verificar com vulkaninfo no rootfs real |
| DRM/KMS | Nós DRM dependem do kernel/driver e permissões | Identificar /dev/dri/card* e renderD*; não assumir acesso direto |
| Wayland / SDL2 / Mesa | Receitas no tree | Base gráfica disponível no sistema/build, não prova do runtime exato |

## Referências upstream

- https://github.com/ROCKNIX/distribution/tree/next/packages/addons/flatpak
- https://github.com/ROCKNIX/distribution/blob/next/packages/addons/flatpak/flatpak.chromium/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/addons/flatpak/flatpak.brave/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/addons/flatpak/flatpak.firefox/package.mk
- https://github.com/ROCKNIX/distribution/blob/next/packages/security/libseccomp/package.mk

## Release RK3326/R36S consultada

A release mais recente consultada é a tag 20261202 (publicada em 02/12/2026). Ela contém a imagem ROCKNIX-RK3326.aarch64-20261201-a.img.gz para R36S/R36H e dispositivos RK3326 relacionados. A variante -b é destinada a outros modelos/clones. Confirmar a variante exata do hardware antes de instalar.

Fonte: https://github.com/ROCKNIX/distribution/releases

## Limitações

Esta matriz é uma leitura de manifests e receitas de compilação. Não foi possível provar por ela que Chromium, Brave, Firefox, Flatpak, Bubblewrap ou WPE estejam presentes no rootfs do usuário. A confirmação exige diagnóstico no aparelho.

## Identificação gráfica — atualização 14/12/2026

A documentação de dispositivo do ROCKNIX identifica R35S/R36S com SoC RK3326, GPU Mali-G31, tela 640×480 e compositor Sway. A tabela de software informa dois caminhos de driver: libmali com OpenGL ES 3.2 e Panfrost com OpenGL 3.1 / OpenGL ES 3.1. Isso não significa que ambos estejam ativos simultaneamente; o driver efetivo deve ser identificado no rootfs em execução.

A release ROCKNIX 20261202 lista a imagem RK3326 ROCKNIX-RK3326.aarch64-20261201-a para a família que inclui Game Console R36S. O changelog da release contém uma correção Vulkan para RK3326; portanto, a presença de Vulkan não deve ser descartada com base em documentação genérica do Mesa. A disponibilidade efetiva e a versão do ICD precisam ser verificadas com vulkaninfo --summary no aparelho.

O diagnóstico Fire4Nix foi ampliado para coletar, sem modificar o sistema: compatibilidade do device tree, nós /dev/dri, driver ligado ao DRM card, módulos do kernel, variáveis Wayland/GBM, presença de ferramentas EGL/Vulkan e resumo de eglinfo/vulkaninfo quando instaladas e quando timeout estiver disponível.

Fontes:
- https://rocknix.org/devices/unbranded/game-console-r35s-r36s/
- https://github.com/ROCKNIX/distribution/releases
- https://docs.mesa3d.org/drivers/panfrost.html

**Limite:** a documentação upstream descreve a família R36S, não identifica a imagem nem o clone específico do usuário. O diagnóstico no aparelho continua obrigatório.