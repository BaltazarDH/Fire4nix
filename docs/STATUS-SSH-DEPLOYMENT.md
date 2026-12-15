# Estado — implantação SSH no ROCKNIX

## Escopo

Preparar uma transferência repetível do Fire4Nix do computador de desenvolvimento para o ROCKNIX, sem depender de GitHub Actions e sem modificar a imagem do sistema.

## Implementado nesta branch

- `deploy/fire4nix-deploy-ssh.sh`: empacota o commit Git atual, exige árvore de trabalho limpa, transfere por SCP e instala em `~/Fire4Nix`.
- Extração em diretório temporário e validação dos arquivos obrigatórios.
- Verificação sintática remota com `sh -n`.
- Backup automático da instalação anterior e tentativa de restauração em caso de falha.
- Registro do commit implantado em `.fire4nix-deployed-commit`.
- `docs/SSH-DEPLOYMENT.md`: requisitos, uso, diagnóstico, abertura manual e reversão.
- README atualizado com o procedimento.

## Segurança / limites

- Não usa sudo.
- Não instala pacotes nem altera `/usr`, serviços ou configurações do ROCKNIX.
- Não encerra processos existentes.
- Não inicia o navegador automaticamente.
- Não desativa a verificação de chave SSH.
- O destino é restrito a `~/Fire4Nix`; backup é mantido.
- A implantação transfere apenas arquivos rastreados no commit selecionado.

## Uso quando o portátil estiver disponível

No clone local limpo, na branch que contém as alterações desejadas:

```sh
sh deploy/fire4nix-deploy-ssh.sh usuario@IP_DO_ROCKNIX
```

Depois:

```sh
ssh usuario@IP_DO_ROCKNIX
cd ~/Fire4Nix
sh scripts/fire4nix-check.sh
```

## Validação pendente

- O script ainda não foi executado em um computador host nem em um ROCKNIX real.
- A sintaxe remota será verificada pelo próprio script no momento da implantação.
- SCP/SSH dependem da configuração e credenciais da imagem instalada.
- A compatibilidade real de navegador, GPU, Wayland e controle continua dependente do diagnóstico e teste no R36S/R36H.
- Nenhuma GitHub Actions foi iniciada.


## Complemento — download direto pela internet

- Adicionado `deploy/fire4nix-install-online.sh` para instalação diretamente no terminal do ROCKNIX, quando o repositório estiver público.
- O script usa HTTPS (curl ou wget), valida gzip e caminhos do tarball antes de extrair, verifica arquivos obrigatórios e sintaxe com `sh -n`.
- Instala em `~/Fire4Nix`, preserva backup timestampado e tenta rollback se a instalação falhar.
- Adicionado `docs/ONLINE-INSTALL-ROCKNIX.md` com comando de download, diagnóstico, abertura manual e reversão.
- README agora documenta o método online.
- O script aceita uma referência explícita (branch, tag ou SHA). O padrão foi fixado no SHA imutável `5ddfed7b92149630b52bb1d9a6b5c3ff1d7b28de5f1304dfc649bead889bca7f`; o usuário pode informar outra referência como argumento.
- O download precisa ocorrer enquanto o repositório estiver público. Depois da instalação, a cópia local não depende de acesso ao GitHub.
- Não requer Git, Python, SSH, token, sudo nem instalação de pacotes no ROCKNIX.

## Validação adicional pendente

- Nenhum teste de execução do instalador foi feito em BusyBox/ROCKNIX ou em hardware.
- Ainda falta executar verificação de sintaxe e testes simulados em host.
- O uso de HTTPS depende de suporte TLS e certificados válidos no sistema.
- Não foi iniciada GitHub Actions.
