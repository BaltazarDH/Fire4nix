# Implantação Fire4Nix por SSH no ROCKNIX

Este procedimento transfere uma cópia versionada do Fire4Nix do computador para o portátil ROCKNIX. Não usa GitHub Actions, não instala dependências no aparelho, não altera arquivos em `/usr` e não inicia o navegador durante a implantação.

## Requisitos no computador

- Clone local do repositório Fire4Nix.
- Git, tar, SSH e SCP disponíveis no terminal.
- Chave SSH ou senha válida para a conta do ROCKNIX.
- Computador e portátil na mesma rede, ou endereço SSH acessível.

No ROCKNIX, o serviço SSH precisa estar habilitado. O endereço IP pode ser consultado nas configurações de rede do sistema. O usuário e a senha dependem da imagem instalada; não presuma credenciais padrão. Na primeira conexão, confira a impressão digital do host antes de aceitá-la.

## Implantação

Abra o terminal na pasta do clone do Fire4Nix, na branch que contém as alterações que deseja testar. O clone precisa estar limpo, sem alterações locais não commitadas.

Execute:

```sh
sh deploy/fire4nix-deploy-ssh.sh usuario@IP_DO_ROCKNIX
```

Exemplo de formato (substitua pelo IP real):

```sh
sh deploy/fire4nix-deploy-ssh.sh root@192.168.1.50
```

O script:
1. Confere dependências e árvore Git limpa.
2. Cria um arquivo compactado do commit atual com `git archive`.
3. Envia o pacote por SCP.
4. Extrai em uma pasta temporária dentro do HOME remoto.
5. Confere os arquivos obrigatórios e executa `sh -n` nos scripts.
6. Move a instalação atual para `~/Fire4Nix.backup.DATAHORA`, se existir.
7. Coloca a nova versão em `~/Fire4Nix` e registra o commit implantado em `.fire4nix-deployed-commit`.

A implantação não usa sudo, não altera o sistema operacional, não instala navegador ou driver gráfico e não encerra processos existentes. O backup anterior é mantido; não é apagado automaticamente.

## Primeiro diagnóstico após a transferência

Conecte-se por SSH e execute:

```sh
cd ~/Fire4Nix
sh scripts/fire4nix-check.sh
```

Para salvar o diagnóstico em um arquivo no ROCKNIX:

```sh
cd ~/Fire4Nix
sh scripts/fire4nix-check.sh > ~/fire4nix-diagnostic.txt 2>&1
```

Para visualizar e copiar o resultado pelo terminal SSH:

```sh
cat ~/fire4nix-diagnostic.txt
```

O diagnóstico é somente leitura. Ele coleta sistema, arquitetura, rede, motores disponíveis, controle, Wayland/DRM, EGL/GLES e Vulkan quando as ferramentas correspondentes já existem.

## Abrir o navegador manualmente

Depois de revisar o diagnóstico:

```sh
cd ~/Fire4Nix
sh Fire4Nix.sh
```

Para abrir um endereço:

```sh
cd ~/Fire4Nix
sh Fire4Nix.sh https://example.org
```

Se nenhum motor compatível estiver instalado, o launcher informará isso. A implantação não tenta instalar Chromium, Firefox, Flatpak ou WPE automaticamente.

## Reversão

A pasta anterior fica preservada como `~/Fire4Nix.backup.DATAHORA`. Para reverter, encerre manualmente uma sessão Fire4Nix que esteja em uso e execute, substituindo o nome pelo backup exibido durante a implantação:

```sh
mv ~/Fire4Nix ~/Fire4Nix.failed
mv ~/Fire4Nix.backup.DATAHORA ~/Fire4Nix
```

Não apague o backup até confirmar que a versão nova funciona no aparelho.

## Limitações e segurança

- O script exige que o clone local esteja limpo; faça commit das alterações que deseja transferir.
- O conteúdo enviado é exatamente o commit atual, não arquivos não rastreados ou alterações soltas.
- O destino é sempre `~/Fire4Nix`; nenhuma instalação global é feita.
- O script não desativa a verificação de chave SSH e não coloca senha em comandos.
- A validação sintática remota não comprova compatibilidade gráfica, funcionamento do navegador ou mapeamento físico do controle.
- O R36S/R36H real ainda precisa ser testado. Guarde o diagnóstico para análise antes de qualquer ajuste específico de GPU ou gptokeyb.
