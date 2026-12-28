# Adventure+ Exploração Lite 2.3.0-rc.2

Esta versão simplifica a instalação. **Os mods são exatamente os mesmos da rc.1**:
quem já joga na rc.1 pode continuar junto e não precisa reinstalar o Minecraft.

## Instalar no Prism

1. Feche o Minecraft.
2. Baixe AdventurePlus.zip. Clique com o botão direito nele e escolha **Extrair tudo**.
3. Abra a pasta extraída e dê dois cliques em **Preparar-Lite.bat**.
4. Aguarde a mensagem **PRONTO**. Depois reabra o Prism e inicie a instância indicada.
   Numa instalação nova, ela se chama **AdventurePlus-Exploracao-Lite-2.3.0-rc.2**.

**Não importe este ZIP diretamente no Prism.** Ele é um atualizador de uma instância
Adventure+ Import já instalada; não instala o pack inteiro do zero.

O instalador encontra a instância automaticamente no Prism, inclusive em AppData
e pastas ocultas. Não é necessário ativar arquivos ocultos ou navegar por uma janela
de pastas. Ele baixa ARACHNID e as dependências automaticamente dos servidores oficiais.

Se houver mais de uma opção compatível, basta digitar o **número** mostrado.
Se não localizar uma instalação portátil/personalizada, você pode **colar o endereço**
da pasta no terminal. O endereço da pasta minecraft ou .minecraft também é aceito.

Se encontrar uma Lite já pronta, ele informa qual instância usar e encerra sem
alterar os mundos, sem recriar a cópia e sem redefinir suas opções gráficas.

## O que é preservado

A atualização cria outra instância e copia os mundos; a original permanece intacta.
Uma pasta de destino incompleta ou diferente nunca é sobrescrita automaticamente.
Se der erro, envie uma foto da mensagem ao Breno.

Continuam os mesmos 387 JARs da rc.1: Aether/Twilight e demais conteúdos preservados,
Sophisticated Backpacks + Core, TrashSlot e ARACHNID 2.5.1 + nosso fix 0.2.0.
Não há alteração de configuração de rede nem do jogo para quem já instalou a rc.1.

ARACHNID vem diretamente da CDN do CurseForge; os três mods adicionais vêm do
Modrinth. Os arquivos são conferidos contra os hashes fixados da seleção testada.
Não é necessário obter CF_API_KEY. Nenhum JAR de terceiros está neste ZIP; o único
JAR incluído é nosso fix MIT, com fonte no repositório.

## Rollback e testes

Para voltar, feche o jogo e abra a instância original. Não mova um mundo que recebeu
mochilas/itens novos para uma instalação que não tenha os respectivos mods.

Esta continua sendo uma pré-release. Rede Hamachi, voz e gameplay com os três amigos
dependem dos testes de vocês. O instalador novo não modifica o desempenho do jogo;
consulte VALIDACAO.md para evidências e pendências do conjunto da rc.1.
