Adventure+ **2.3.0-rc.1 — Exploração Lite**, pré-release para teste do Breno e amigos.

- ARACHNID 2.5.1 + fix independente 0.2.0.
- Sophisticated Backpacks, Sophisticated Core e TrashSlot.
- Seleção de 13 efeitos/menus retirada somente da cópia; dimensões e conteúdo do mundo preservados.
- Opções gráficas mais leves e ARACHNID em LOW.

**Como instalar:** baixe AdventurePlus.zip, extraia e leia LEIA-ME.md. Baixe o
ARACHNID 2.5.1 pelo [arquivo oficial](https://www.curseforge.com/minecraft/mc-mods/arachnid/files/10531087)
na pasta Downloads; depois execute Preparar-Lite.bat e escolha a instância Import2
original. O instalador cria OUTRA instância e preserva os mundos originais.
Os três jogadores precisam da mesma seleção. Breno já está com a cópia local preparada.

O ZIP não inclui JARs de terceiros; o único JAR incluído é nosso fix MIT.
O SHA-256 local identifica o ARACHNID baixado do site oficial; a conferência do hash
pela API foi dispensada expressamente pelo Breno. Não há chave/API exigida.

**Testes executados:** bytecode real das cinco classes, 16 intervenções, testes
de colisão/visão/metadados, inicialização, mundo copiado, salvamento e evento manual
com duas Wolf Spiders a 103 blocos; instalador extraído do ZIP e todos os 387 hashes.
Autoteste do motor e sintaxe passaram. Nenhum crash no ensaio.

**Ainda é teste:** rede Hamachi entre três jogadores, voz, exploração sustentada,
mochilas com itens, combate e eventos naturais precisam da sessão de vocês.
Há mensagens ERROR de compatibilidade/recursos da base; não é uma entrega declarada
sem erros. Não demonstramos ganho percentual ou solução do limbo. Consulte VALIDACAO.md.

Rollback: feche o jogo e volte à instância original. Não leve um mundo com itens
novos para uma instalação que não tenha os respectivos mods.

Esta pré-release **não altera a release estável 2.2.1**, o bootstrap latest, a main
ou o pacote estável existente. Não use o bootstrap estável para instalar esta versão.
