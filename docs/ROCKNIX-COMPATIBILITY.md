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
| Wayland / SDL2 / Mesa | Receitas no tree | Base gráfica disponível no sistema/build |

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
