# Adventure+ ARACHNID Fix 0.2.0

Port independente para **ARACHNID 2.5.1 / Forge 1.20.1**, licença MIT.
O mod original não é incluído nem redistribuído. Esta versão recusa ARACHNID 2.0.0.

Preserva as políticas do fix 0.1.2: um alvo por evento, spawn exterior a 80–120
blocos em piso natural carregado, limite de três criaturas, adiamento quando há
criatura de evento próxima, teias de evento desativadas, alcance/despawn coerentes,
colisão varrida nos saltos e bloqueio de ataques sem visão do alvo.

O port usa `SpiderEntity$LivingTarget` e `SpiderBrain.sees(headPos(), target)`.
A chamada original de ataque continua responsável por aliados/pets, dano e efeitos.
Não altera as novas rotinas oficiais de digestão, qualidade gráfica ou domesticação.

Compilar com JDK que suporte `--release 17`: `python build.py`.
Testar com as bibliotecas já instaladas do Prism:
`python test.py CAMINHO_DO_ARACHNID_2.5.1.jar`.

Os testes executam os cinco transformadores no bytecode real e verificam pilha,
campos/métodos usados por reflexão, recusa de assinatura incompatível, metadados,
colisão, ataques visíveis/bloqueados e limites. Não substituem testes de eventos
e multiplayer em jogo. Stubs e classes de teste não são incluídos no JAR.
