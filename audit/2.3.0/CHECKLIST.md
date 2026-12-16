# Checklist de homologação: Adventure+ 2.3.0

Sequência obrigatória definida por Breno. Cada fase depende da anterior; falha em um
portão bloqueia as seguintes. Tudo ocorre em cópias. Nenhum mundo original é tocado.
Este checklist registra requisitos, não comprova execução nem concede aprovação.

**Estado atual: Portão 0 bloqueado.** `CF_API_KEY` não está disponível no ambiente
verificado. Breno aprovou explicitamente o limite de 10% sustentado e o protocolo de
medição em 16/12/2026; isso não desbloqueia os outros requisitos do Portão 0.
As evidências históricas da auditoria continuam válidas, mas não concluem fases futuras.
O [HOMOLOGACAO.md](HOMOLOGACAO.md) detalha os procedimentos; em caso de divergência
de ordem/aprovação, prevalece este checklist.

## Fase 0: Pré-requisitos bloqueantes

- [ ] Breno disponibiliza `CF_API_KEY` no ambiente local, nunca no chat nem no Git.
- [ ] Completar `mods-lock.json`: obter SHA1 oficial e identidade projeto/arquivo das
  13 entradas CurseForge pela API; confirmar as licenças. Os 15 SHA256 locais e os
  12 SHA512 Modrinth já registrados não substituem essas verificações.
- [ ] Validar Aether oficial: projeto 255308, arquivo 6134920, SHA1 igual ao local
  `fb6af601028e399016271bc166fd1de888680de7`. Se divergir, o JAR local não corresponde
  ao arquivo oficial consultado; bloquear e investigar sem substituição automática.
- [x] Breno aprovou explicitamente, em 16/12/2026 neste chat, o limite de 10% sustentado
  de regressão em MSPT/FPS e o protocolo de medição do HOMOLOGACAO.md.

**Portão 0:** chave válida, lock completo, licenças confirmadas, Aether validado e
protocolo/limite aprovados. Sem isso, nenhuma integração nem avanço à Fase 1.
SHA1 deve vir do campo oficial da API, não de cache nem de cálculo local renomeado.

## Fase 1: Baseline antes de qualquer candidato

- [ ] Criar instância limpa 2.2.1 pelo instalador; registrar inventário, logs e hashes.
  A cópia de arquivos existente não atende a este item.
- [ ] Medir RAM, FPS e MSPT: mundo parado, exploração, combate e área com animais,
  conforme os cenários fixos do HOMOLOGACAO.md.
- [ ] Contar erros em latest.log e debug.log separadamente e comparar ao histórico
  de 405 ERROR/FATAL, sem somar os logs como eventos únicos.
- [ ] Rodar o instalador duas vezes e comprovar inventário/hashes iguais.
- [ ] Remover deliberadamente um JAR somente da cópia e comprovar reparação ao hash pinado.

**Portão 1:** baseline medido e reproduzível. Sem números, não há prova de regressão.

## Fase 2: Regressão da base

- [ ] Inicialização completa sem erro fatal.
- [ ] Mundo novo.
- [ ] Mundo existente copiado; hashes dos originais antes/depois, sem escrevê-los.
- [ ] Logs sem erro novo de mixin ou datapack.
- [ ] Fixes R0–R4, Residual, Performance Lite, Create Repair, Create, Iron's Spells,
  Lootr e PlayerRevive funcionando.
- [ ] Resolver/documentar seleção Fabric/Flywheel e comportamento de Distraction Free
  Recipes sem EMI; testar as decisões na cópia. Os bloqueios anteriores continuam abertos.
- [ ] Rollback para 2.2.1 na cópia, com current.json restaurado byte a byte.
  O ensaio offline já realizado não equivale ao rollback completo em jogo.

**Portão 2:** base 2.2.1 sem candidatos reproduzindo o estado anterior e sem bloqueios
de Fabric/Flywheel/EMI. Nenhum candidato entra para tentar resolver um baseline não validado.

## Fase 3: Candidatos, um por vez

Ordem definida, do menor risco ao maior:

1. **BetterF3 7.0.2 — cliente.** F3, F3+M, F3+H, escala de interface e shaders.
   Cloth Config obrigatório nesta build; instalado 11.1.136.
2. **ChatAnimation 1.3.6 — cliente.** Cabeças, rolagem longa, histórico e comandos;
   conferir Chat Heads, Longer Chat History e No Chat Reports.
3. **Skin Restorer 2.11.1 — servidor.** Antes de liberar, documentar que skins vêm de
   Mojang, Ely.by ou URL externa. World Host com visitante, reconexão e troca de skin.
4. **Simply Swords 1.56.0.** Somente após licença específica confirmada e tabela de
   balanceamento; testar armas, escudo, habilidades e feitiços juntos.
5. **Naturalist 4.0.3.** Somente após licença confirmada. Contar entidades por tipo/bioma
   a cada 30s por 10min, após 5min de aquecimento, três repetições. Comparar densidade,
   mob cap, RAM, FPS e MSPT com a 2.2.1.

Para **cada** candidato, anexar resultado, responsável, horário e evidência na matriz:

- [ ] SHA1 e SHA512 conferidos com API oficial; SHA256 local registrado.
- [ ] Logs antes/depois sem erro novo atribuível ao candidato.
- [ ] Regressão MSPT/FPS dentro do limite aprovado.
- [ ] Rollback testado, com retorno ao baseline conferido.
- [ ] Hash anterior registrado para qualquer JAR substituído; se não houver troca,
  registrar explicitamente “não aplicável — nenhum JAR substituído”.

**Portão 3 por candidato:** se qualquer item falhar, retirar o candidato da 2.3.0,
restaurar/conferir a base e documentar a exclusão antes de avaliar o seguinte.
Não testar candidatos novos simultaneamente. A Fase 4 valida a combinação final dos aprovados.
VeinMiner adicional segue rejeitado por duplicidade; Cape Provider continua excluído.

## Fase 4: Multiplayer e voz

- [ ] World Host com dois jogadores em redes reais distintas; registrar portas,
  saída do host, comportamento do visitante e reentrada.
- [ ] Simple Voice Chat funcionando nos dois sentidos.
- [ ] Skins e chat funcionando com visitante, com os candidatos aprovados ativos.

Responsáveis: Breno + segundo jogador a designar. Não é teste executável sozinho;
localhost não substitui a rede real. A verificação específica de Skin Restorer da
Fase 3 também requer visitante, quando esse candidato for avaliado.

**Portão 4:** World Host e voz funcionando com a combinação final de candidatos.

## Fase 5: Decisões não técnicas

- [ ] Breno aceita ou recusa skins externas.
- [ ] Decidir manter, desativar ou remover ngrok/Custom LAN. Permanece preservado e
  não executado nesta entrega; qualquer mudança futura ocorre primeiro na cópia.
- [ ] Revisar gcpath do All The Leaks; a função ainda não foi confirmada.
- [ ] Acordar com os amigos antes de liberar recursos de rede ou de dados.
  Não enviar mensagens automaticamente: a entrega atual não autoriza contato.

Essas decisões precisam estar resolvidas antes de qualquer liberação. Autorização para
testar um candidato não equivale à aceitação do recurso pelos jogadores.

## Fase 6: Entrega

- [ ] Matriz final com testes executados separados dos manuais pendentes e responsáveis.
- [ ] CHANGELOG e documentação atualizados para o resultado efetivo.
- [ ] Aprovação final explícita de Breno registrada.
- [ ] Só depois dessa aprovação, alterar version.json para 2.3.0 com engine/canal coerentes.
- [ ] Nenhuma tag, release ou mensagem aos jogadores antes da aprovação; autorização de
  publicação não está implícita na auditoria. Não reutilizar tags nem publicar como latest.

**Portão final:** aprovação explícita de Breno. Mesmo após aprovação da homologação,
publicação/contato só podem ocorrer no escopo explicitamente autorizado.

## Como registrar um portão

Marcar itens somente com evidência suficiente. Cada resultado deve identificar instância,
versão/hash, responsável, data, evidências e decisão. Falha mantém os portões seguintes
bloqueados; pendência não vira aprovação por passagem de tempo. Guardar tokens, IPs e logs
com dados pessoais fora do Git. Atualizar também integration-status.json ao mudar um portão.
