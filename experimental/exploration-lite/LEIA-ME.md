# Adventure+ Exploração Lite 2.3.0-rc.1

**Pré-release para Breno e amigos testarem. Não substitui a versão estável 2.2.1.**

Inclui a seleção Lite (13 efeitos/menus retirados), Sophisticated Backpacks + Core,
TrashSlot, ARACHNID 2.5.1 e Adventure+ Arachnid Fix 0.2.0. Mantém Aether, Twilight
Forest, Create, magias e os conteúdos existentes. Os três jogadores precisam da
mesma seleção para jogar juntos.

## Preparar no Prism

1. Feche o Minecraft. Baixe **arachnid-2.5.1.jar** pelo botão Download do
   [arquivo oficial 10531087](https://www.curseforge.com/minecraft/mc-mods/arachnid/files/10531087).
   Deixe o arquivo na pasta Downloads.
2. Extraia AdventurePlus.zip numa pasta e execute **Preparar-Lite.bat**.
3. Selecione a pasta da instância Import2 original (a pasta que contém
   `instance.cfg` e `mmc-pack.json`; no Prism, use o botão Pasta para localizá-la).
4. Aguarde. O instalador confere a base testada e cria **outra instância**, chamada
   `AdventurePlus-Exploracao-Lite-2.3.0-rc.1`, ao lado da original. Atualize/reabra o
   Prism e inicie a nova. Os mundos são copiados, e o original permanece intacto.

Breno: a instância **AdventurePlus-Exploracao-Lite-TESTE** já recebeu os mesmos
JARs e ajustes neste computador. Não é necessário aplicar o instalador nela.

Se a base não for a mesma testada, a preparação para antes de alterar o original.
Não force a continuação nem misture JARs de versões diferentes. Se a pasta de destino
já existir, ela é preservada e o instalador pede outro destino; não apaga nada.

Os JARs Sophisticated/TrashSlot são baixados do Modrinth com versões fixadas.
O ARACHNID é baixado manualmente do CurseForge. **Nenhum desses JARs de terceiros
está neste ZIP.** O único JAR incluído é nosso fix independente, MIT, com fonte no repositório.
O SHA-256 do ARACHNID é calculado localmente a partir do download oficial usado no
teste; a conferência pela API foi dispensada pelo Breno. Isso está registrado no manifesto.

## Ajustes e testes de vocês

Renderização 8 chunks, simulação 5, limite 60 FPS, gráficos rápidos, partículas
reduzidas, sombras de entidades desligadas, menor mistura de biomas e mipmaps 2.
ARACHNID em qualidade LOW. Não aumenta a RAM alocada; o host tem 16 GB no total.
Mantenha shaders desativados e feche aplicativos pesados antes de abrir o jogo.

Primeiro testem a cópia do mundo: abrir mochila, colocar e retirar itens, salvar,
reconectar, correr juntos e conversar por voz. Não descartem itens valiosos no
TrashSlot até verificarem o comportamento. Eventos do ARACHNID e os saltos/ataques
precisam de teste real de gameplay com vocês; os testes automáticos não cobrem tudo.

Esta versão não comprova correção do limbo pelo Hamachi nem aprovação no limite
de regressão de 10%. Anotem travadas, horário e situação para comparação dos logs.
As configurações de rede foram preservadas. Nenhuma mensagem é enviada aos amigos
pelo instalador.

## Rollback

Feche o jogo e volte à **instância original**, que o instalador não altera.
Os JARs retirados da cópia ficam em `antes-do-lite`, com as opções gráficas anteriores.
Para reverter um mundo que já recebeu mochilas/itens novos, use a cópia anterior
ao Lite. Não abra esse mundo numa instalação sem os mods que guardam seus itens.
Mantenha a instância original e seus mundos até concluir os testes.

O bootstrap estável e seu `current.json` não são usados nem alterados por este
instalador separado. Não use o bootstrap `latest` para instalar esta pré-release.
