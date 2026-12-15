# Auditoria do perfil de controle — 14/12/2026

## Escopo

Revisão estática de `input/fire4nix.gptk` contra a implementação pública do gptokeyb em `EmuELEC/gptokeyb`. Isso confirma a sintaxe e a interpretação no código consultado; não confirma a versão embarcada no ROCKNIX nem o comportamento físico no R36S/R36H.

Referência consultada: `gptokeyb.cpp` e `README.md` do repositório upstream EmuELEC/gptokeyb.

## Mapeamento analógico

- `left_analog_as_mouse = true` habilita o analógico esquerdo como mouse.
- `left_analog_up/down/left/right = mouse_movement_*` é reconhecido pelo parser: a ocorrência de `mouse_movement_up` ativa o modo mouse; os demais eixos também são tratados como movimento.
- `fake_mouse_scale = 512` e `fake_mouse_delay = 16` correspondem aos valores padrão declarados na implementação consultada.
- Os deadzones `deadzone_x = 15000` e `deadzone_y = 15000` também correspondem aos valores padrão da implementação.
- O analógico direito permanece mapeado para setas; cima/baixo têm repetição configurada. Isso oferece navegação por foco sem retirar o ponteiro do analógico esquerdo.

**Não alterar agora a escala do mouse.** O README upstream menciona `mouse_scale = 8192` em um trecho explicativo, mas a estrutura e o código consultados usam o campo `fake_mouse_scale`. Não há evidência suficiente para substituir o campo atual por `mouse_scale`; a velocidade real deve ser medida no aparelho.

## Botões e hotkeys

- O parser upstream reconhece os sufixos `_hk` para combinações hotkey + botão.
- Os modificadores `add_ctrl`, `add_shift` e `add_alt` são reconhecidos como linhas separadas.
- O perfil usa esses recursos para histórico, sair, recarregar, navegação voltar/avançar e atalhos de abas.
- O código upstream declara que modificadores não são repetidos; o perfil não depende de repetição em combinações modificadas.
- `l3 = mouse_right` e `r3 = mouse_left` são interpretados como botões do mouse.

## Riscos ainda abertos

1. A versão de gptokeyb presente na imagem ROCKNIX do usuário pode divergir do repositório consultado.
2. O identificador lógico SDL de cada botão pode variar conforme a revisão do controle e a base SDL carregada.
3. A sensibilidade, a direção dos eixos, o clique L3/R3 e a captura do dispositivo precisam ser testados fisicamente.
4. A sessão evita iniciar uma segunda instância quando encontra qualquer processo chamado `gptokeyb`. Isso evita concorrência, mas pode reutilizar uma instância externa com outro perfil; a política foi mantida conservadora para não criar duas instâncias que disputem o controle.

## Procedimento de validação no dispositivo

1. Execute `sh scripts/fire4nix-check.sh` e guarde a saída.
2. Execute `sh scripts/fire4nix-launch.sh --list` para registrar os motores instalados.
3. Inicie Fire4Nix e confirme: D-pad move o foco; analógico esquerdo move o ponteiro; R3 clica; L3 executa clique direito; analógico direito move o foco; Select + cada botão de atalho envia a combinação esperada.
4. Registre se o ponteiro está lento, rápido, invertido ou tremendo. Só então ajustar `fake_mouse_scale` e deadzones.

## Conclusão

A sintaxe principal do perfil atual é compatível com o parser upstream consultado. Nenhuma alteração nos valores analógicos é recomendada antes do teste no R36S/R36H.
