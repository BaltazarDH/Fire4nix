# Fire4Nix

Navegador leve para portáteis ROCKNIX/RK3326, desenvolvido como uma camada de interface e inicialização sobre um motor de navegação disponível no sistema.

> Estado: protótipo de integração. Ainda não é um navegador validado no R36S/R36H físico.

## Objetivo da primeira versão

1. Detectar os motores instalados sem presumir que estejam presentes.
2. Priorizar WPE/Cog quando houver runtime compatível; usar Chromium/Brave/Firefox como alternativas.
3. Verificar Wayland e registrar diagnósticos antes de iniciar.
4. Manter interface, motor e controles separados.
5. Não instalar bibliotecas no rootfs nem alterar drivers do ROCKNIX.

## Começar

```sh
sh scripts/fire4nix-check.sh
```

Para listar motores encontrados:

```sh
sh scripts/fire4nix-launch.sh --list
```

Para abrir uma URL:

```sh
sh scripts/fire4nix-launch.sh https://example.org
```

O launcher não baixa motores automaticamente. A presença de uma receita no código-fonte do ROCKNIX não significa que o pacote esteja instalado na imagem do aparelho.

## Motores previstos

- WPE WebKit / Cog (preferencial quando runtime AArch64 completo e compatível estiver disponível).
- Chromium Flatpak: org.chromium.Chromium.
- Brave Flatpak: com.brave.Browser.
- Firefox Flatpak: org.mozilla.firefox.
- Binários nativos, quando presentes.

## Segurança e compatibilidade

- TLS/certificados não são desativados.
- Nenhum LD_LIBRARY_PATH global é sobrescrito.
- Nenhum arquivo em /usr é alterado.
- Diagnósticos não coletam histórico, senhas ou conteúdo de navegação.
- Não executar como root se não for necessário.

## Documentação

- docs/ARCHITECTURE.md
- docs/ROCKNIX-COMPATIBILITY.md

## Base histórica

O desenvolvimento aproveita a pesquisa e os módulos do repositório histórico Baltdh/Fire4nix. O código antigo contém experimentos e snapshots que precisam ser auditados antes de serem importados. Não considerar ZIPs antigos como releases prontos.
