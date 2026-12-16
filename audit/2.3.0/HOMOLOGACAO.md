# Protocolo de homologação após desbloquear a Etapa 0

Status atual: **manual pendente**. Responsável: Breno, com segundo jogador a designar
para multiplayer. Executar apenas nas cópias. Este documento não é evidência de execução.

A sequência obrigatória e os portões estão em [CHECKLIST.md](CHECKLIST.md).
Não avançar fases com portão anterior pendente. Os detalhes abaixo não autorizam execução
antecipada, integração, mudança de versão ou publicação.

## Porta de entrada

Confirmar Aether oficial/local e funcionamento, solucionar Fabric/Flywheel/EMI, concluir
hashes e licenças, reproduzir instalação limpa 2.2.1 e medir baseline antes de adicionar mods.
Não elevar “elegível estaticamente” a “aprovado na Etapa 1”. Registrar a decisão por candidato.
Não abrir mundo original nem executar o bootstrap online para a branch experimental.

Limite e protocolo **aprovados explicitamente por Breno em 16/12/2026 neste chat**:
piora sustentada **maior que 10%** de FPS ou MSPT em qualquer cenário bloqueia o candidato.
Definição aprovada: três janelas consecutivas de
60s, confirmadas em pelo menos duas das três repetições. Comparar FPS mediano e 1% low,
MSPT p50/p95; congelar o método antes de medir, não ajustar o limite depois de ver resultados.
RAM não tem limiar numérico definido: registrar heap e RSS e bloquear OOM/crash; discutir
um limite adicional com base no orçamento real de memória. Sem números prévios não há aprovação.

## Cenários fixos

Manter hardware, driver, Java/Forge, RAM alocada, resolução, shaders, limite de FPS,
distância de renderização/simulação, dificuldade, clima, horário e versões iguais.
Registrar todos esses campos na ficha da execução. Desativar somente variações de teste
acordadas previamente; Dynamic FPS deve permanecer consistente entre ambas as medições.
Não comparar janela sem foco com janela ativa. Não comparar FPS limitado sem registrar o teto.

Usar cópias separadas do mesmo snapshot/seed para baseline e para cada candidato. Aquecer
5min e medir 10min, três repetições, com checkpoints e rota/ações anotados:

1. Mundo parado: mesmas coordenadas e direção da câmera, sem menu aberto.
2. Exploração: rota e velocidade fixas, área nova equivalente em cópias de mesma seed;
   não reutilizar chunks já gerados num lado e novos no outro.
3. Combate: mesmo alvo, armadura, equipamento e sequência; registrar duração, poderes,
   efeitos, mortes e loot. Incluir armas e feitiços antigos.
4. Área de animais: mesmos biomas e posições, contagem por espécie a cada 30s,
   mob cap/entidades totais; comparar com e sem Naturalist usando cópias equivalentes.

Coletar RAM/RSS/heap, FPS p50/1% low e MSPT p50/p95 com ferramentas já presentes e
mesma configuração. Guardar arquivos/exportações brutos, horário e checksum por execução.
Spark sozinho não fornece FPS do cliente como substituto da medição visual apropriada.

## Instalar, atualizar e reparar

Primeiro revisar o motor para que todos os downloads/reparações verifiquem hashes pinados
e o esquema completo do lock; os novos campos de hash nesta branch ainda não mudam essa
política do motor. Integração futura deve registrar id/name/source/projectId/versionId/
filename/sha256/sha512 quando disponível/side/dependencies/license/redistributionAllowed,
preservar identificadores legados necessários ao motor e não duplicar bibliotecas.

Para cada candidato aprovado, um de cada vez: guardar inventário antes/depois, hashes de
qualquer JAR substituído e destino do backup. Não editar JAR embutido manualmente para
deduplicar, pois isso altera hashes/assinaturas/licenças. Usar builds oficiais verificadas.

- Instalação limpa numa instância nova e atualização de outra cópia 2.2.1.
- Rodar a rotina duas vezes: comparar inventários relativos e hashes, sem duplicações,
  perdas de mods preservados ou alterações de mundo.
- Remover deliberadamente um JAR somente da cópia; reparar; comparar hash com pin oficial.
- Registrar backup e testar restauração antes de apagar qualquer cópia de homologação.

Depois dos bloqueios resolvidos: atualizar engine validations/counts, autotestes, install/
update/repair/backup, CHANGELOG e documentação dos jogadores. Definir version.json
2.3.0 **somente após aprovação final explícita de Breno**, com canal coerente com a
distribuição autorizada. Não rotular uma prévia como stable.
O asset final continua `AdventurePlus.zip`; o bootstrap atual aceita só tags estáveis, portanto
uma pré-release exige fluxo de teste explícito separado. Nenhuma publicação está autorizada.

## Jogo e multiplayer

Boot sem fatal, mundo novo e mundo existente copiado; confirmar hashes dos originais antes
e depois. Verificar JEI/receitas, habilidades/encantamentos, spawns, skins, F3/chat e mineração
em cadeia existente. Repetir Create (incluindo renderização/contraptions), Create Repair,
Iron's Spells, PlayerRevive, Lootr e regressão dos fixes R0–R4/Residual/Performance Lite.

World Host: host e convidado em redes reais distintas, sem modificar autenticação.
Registrar versões e lado de cada mod, portas/protocolos observados e mecanismo usado
(relay/conexão direta quando identificável); não supor a porta de jogo ou voz.
Testar entrada/saída de convidado, fechamento do host, reconexão, skins do host/visitante
e voz bilateral via Simple Voice Chat. Não publicar IPs, tokens ou identificadores pessoais
no relatório versionado; guardar evidência detalhada privadamente.

Comparar latest.log/debug.log e crash-reports por execução, não sobrescrever o baseline.
Separar erros anteriores (logger/mensagem/stack) dos novos; contagens sozinhas não atribuem
causa. Novo crash, mixin/datapack atribuível, hash errado, licença impeditiva, regressão acima
do limite ou quebra dos mods preservados bloqueia o candidato. Reverter a cópia e repetir
o baseline antes de atribuir erro compartilhado ao próximo candidato.

## Aprovação final

Preencher a matriz com evidência e resultado por teste, registrar pendências/quem executa,
testar rollback completo e solicitar aprovação final de Breno. Nenhuma tag, release ou
mensagem aos jogadores antes dessa aprovação. Não reutilizar tags. Eventual publicação
de teste exige autorização específica, pré-release nova e nunca latest.
