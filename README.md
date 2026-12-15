# Minecraft Friends — Adventure+ Online Edition

Repositório: https://github.com/strteamservidores/modpack

## Administrador — primeira publicação

1. Extraia o pacote do repositório em uma pasta vazia. Envie **o conteúdo** da pasta (incluindo `.github`) ao repositório, não o ZIP inteiro. Sugestão com Git no Windows, a partir dessa pasta:

```powershell
git init -b main
git add .
git commit -m "Adventure+ 2.0.0 Online Edition"
git remote add origin https://github.com/strteamservidores/modpack.git
git push -u origin main
```

2. Confira os arquivos na página do GitHub. Na aba Actions, escolha **Publicar Adventure+ estavel** e **Run workflow** na branch main. Se necessário, habilite Actions e a permissão de escrita do token do workflow conforme as configurações do repositório. A rotina valida sintaxe PowerShell, executa o autoteste e publica os três arquivos de release. Se preferir publicar manualmente, crie uma release com a tag `v2.0.0` e envie `AdventurePlus.zip`, `AdventurePlus.zip.sha256` e `Minecraft-Friends.bat` do pacote de release fornecido à parte. Marque como latest, não prerelease.
3. Teste o BAT em seu PC antes de distribuí-lo. Não há teste automático de Minecraft nem multiplayer.
4. Link permanente para amigos (funciona somente depois da publicação): https://github.com/strteamservidores/modpack/releases/latest/download/Minecraft-Friends.bat

## Amigos

Baixe o BAT uma vez e execute no Windows x64. Ele consulta a última release estável pública. Aceite a atualização do instalador, se houver. Escolha **1 — Instalar tudo / Atualizar** para sincronizar o jogo; **7** para jogar; **14** para abrir o launcher. Não é necessário Git nem conta no GitHub. O Minecraft requer licença; o instalador não altera a autenticação do jogo. O assistente inicial e downloads restritos podem exigir intervenção.

## World Host — v2.1.0

A opção 1 (ou 12 para mods) instala World Host 0.5.2 e move os mods de compartilhamento anteriores ativos para o backup da instância. Faça a homologação em uma cópia, teste um mundo novo com contas licenciadas e confirme o Simple Voice Chat antes de abrir mundos existentes. Não publique como última release estável até validar os testes. O BAT atual não precisa ser substituído após a publicação.

## Futuras versões

Altere `installer/` e `installer/version.json` (ex.: 2.0.1), atualize `CHANGELOG.md`, teste e envie o commit ao GitHub. Execute novamente o workflow de publicação. Nunca substitua o ZIP de uma versão publicada; use nova tag. A opção 1 permanece necessária para aplicar alterações no modpack. Atualizações de mods devem ser homologadas, não simplesmente escolhidas pela versão mais recente. Revise também o motor v1.8, que possui regras de validação específicas para a lista de mods atual.

## Segurança e limites

O BAT executa scripts do repositório do administrador após conferir SHA256 de metadados do GitHub via HTTPS e executar o autoteste. Isso verifica integridade, não assinatura digital independente. Proteja sua conta com 2FA, restrinja colaboradores e proteja a branch principal. Não inclua tokens, credenciais, mundos, contas ou JARs no repositório. A última cópia validada do instalador permanece no disco caso uma consulta/download falhe. O cache não é um rollback dos mods/mundos; os backups da v1.8 continuam sendo usados. Não há sincronização automática de todos os arquivos do jogo na inicialização; use opção 1. A primeira instalação precisa de conexão e release pública. Caso a atualização do próprio BAT seja necessária no futuro, redistribua-o. Não há garantia de execução offline de downloads ainda ausentes.
