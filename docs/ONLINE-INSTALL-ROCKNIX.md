# Download e instalação direta no ROCKNIX

Este é o método para instalar o Fire4Nix usando a conexão de internet do R36S/R36H, sem computador, Git, SSH, token ou GitHub Actions.

## Condição de acesso

O repositório `BaltazarDH/Fire4nix` precisa estar **público durante o download**. O script usa HTTPS para buscar o arquivo-fonte no GitHub. Depois de concluir a instalação, o repositório pode voltar a ser privado: os arquivos instalados ficam no portátil e não dependem de acesso contínuo ao GitHub.

Enquanto estiver público, o código e o histórico do repositório ficam acessíveis a qualquer pessoa. Confira antes se não há credenciais, tokens ou dados privados versionados.

## Comando no terminal do ROCKNIX

Com o repositório público, execute:

```sh
cd /tmp
wget -O fire4nix-install-online.sh https://raw.githubusercontent.com/BaltazarDH/Fire4nix/feature/ssh-deploy-rocknix/deploy/fire4nix-install-online.sh
sh fire4nix-install-online.sh
```

Se `wget` não estiver disponível, use `curl`:

```sh
cd /tmp
curl -fL https://raw.githubusercontent.com/BaltazarDH/Fire4nix/feature/ssh-deploy-rocknix/deploy/fire4nix-install-online.sh -o fire4nix-install-online.sh
sh fire4nix-install-online.sh
```

O script também aceita uma referência explícita:

```sh
sh /tmp/fire4nix-install-online.sh feature/ssh-deploy-rocknix
```

## O que o instalador faz

1. Baixa o arquivo compactado do GitHub por HTTPS.
2. Verifica se o download existe e se o gzip está íntegro.
3. Rejeita entradas de arquivo com caminhos absolutos ou tentativa de subir diretórios.
4. Extrai em uma pasta temporária.
5. Confere arquivos obrigatórios e valida a sintaxe dos scripts com `sh -n`.
6. Preserva a instalação anterior em `~/Fire4Nix.backup.DATAHORA`.
7. Instala em `~/Fire4Nix` e registra a referência em `.fire4nix-deployed-ref`.
8. Tenta restaurar o backup se houver falha após a troca.

Não usa `sudo`, não instala pacotes, não modifica `/usr`, não altera serviços e não inicia o navegador.

## Após instalar

Execute o diagnóstico:

```sh
cd ~/Fire4Nix
sh scripts/fire4nix-check.sh
```

Para guardar o resultado:

```sh
sh scripts/fire4nix-check.sh > ~/fire4nix-diagnostic.txt 2>&1
cat ~/fire4nix-diagnostic.txt
```

Só depois de analisar o diagnóstico, abra manualmente:

```sh
cd ~/Fire4Nix
sh Fire4Nix.sh
```

## Reversão

Não apague o backup. Para restaurar, substitua o nome pelo diretório indicado pelo instalador:

```sh
mv ~/Fire4Nix ~/Fire4Nix.failed
mv ~/Fire4Nix.backup.DATAHORA ~/Fire4Nix
```

## Limitações

- O download direto requer internet funcional e certificados TLS válidos no ROCKNIX.
- O repositório precisa permanecer público até o término do download.
- O padrão usa o SHA imutável `f549b22d5e0d2afbd6b3003e80e9b6d3dfc2d90c775183b8345e0460a3b82ffe`, para baixar uma fotografia reproduzível do código. É possível informar outra branch, tag ou SHA como argumento.
- A validação do pacote não prova compatibilidade do motor gráfico, renderização, áudio ou controles no aparelho.
- Nenhuma validação física foi feita; o R36H ainda precisa ser testado.
