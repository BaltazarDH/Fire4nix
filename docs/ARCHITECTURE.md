# Arquitetura inicial

## Princípio

Fire4Nix será um shell pequeno. O motor de renderização será uma dependência separada e detectada em tempo de execução. Isso evita distribuir um WebKit/Chromium completo dentro do pacote do launcher.

## Componentes

- scripts/fire4nix-check.sh: diagnóstico não destrutivo do sistema, sessão gráfica, rede e motores conhecidos.
- scripts/fire4nix-launch.sh: seleção explícita ou automática do motor e abertura da URL.
- ui/: interface 640x480, página local e teclado virtual (próxima fase).
- input/: perfil gamepad/gptokeyb e testes de mapeamento (próxima fase).
- tests/: testes host-side e fixtures (próxima fase).

## Ordem de seleção

1. Motor definido em FIRE4NIX_ENGINE.
2. WPE/Cog nativo somente quando executável e runtime forem encontrados.
3. Chromium Flatpak.
4. Brave Flatpak.
5. Firefox Flatpak.
6. Binários nativos Chromium/Firefox.

O launcher não deve assumir que flatpak existe nem tentar instalar pacotes automaticamente. O modo --list mostra os candidatos e --check faz validação sem iniciar janela.

## Por que não incorporar o motor

O código ROCKNIX next declara add-ons Chromium e Brave para AArch64 via Flatpak; Chrome está limitado a x86_64 no manifesto consultado. Isso é uma integração de distribuição, não garantia de que esses aplicativos estejam pré-instalados na imagem RK3326. WPE não apareceu como pacote pronto na árvore consultada. Por isso, Fire4Nix precisa detectar recursos reais no aparelho.

## Portões de qualidade

- Não marcar navegador funcional com base apenas em compilação.
- Confirmar ELF AArch64, ABI, bibliotecas transitivas e subprocessos do runtime WPE.
- Confirmar socket Wayland real e renderização 640x480.
- Testar HTTP e HTTPS com certificados válidos.
- Testar gamepad e analógicos no hardware.
- Preservar rollback e nunca escrever no rootfs.

## Estado conhecido

A auditoria histórica documenta que a interface SDL antiga continha uma ponte que registrava comandos em journal sem comprovar navegação real. O novo caminho deve evitar tratar retorno de sucesso do bridge como prova de que uma página foi carregada.
