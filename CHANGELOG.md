## v2.3.0 - Expansão em auditoria (não lançada)

- Breno aprovou explicitamente o limite de 10% sustentado e o protocolo de medição; os demais requisitos do Portão 0 seguem bloqueados. Guia local de configuração de CF_API_KEY documentado, sem credenciais.
- Checklist de Breno registrado com Fases 0–6 sequenciais, candidatos avaliados um por vez e mudança de version.json somente após aprovação final explícita. Portão 0 permanece bloqueado.
- Branch experimental com inventário recursivo Adventure+/BMC4, sete pareceres e matriz de homologação em `audit/2.3.0`.
- SHA256 local dos 15 itens existentes no lock; SHA512 oficial Modrinth confirmado para 12. Validação CurseForge pendente (API 403); hashes locais não equivalem a homologação.
- Baseline 2.2.1 pinado preservado; cópias de mundos verificadas e rollback offline de cache/instalador ensaiado. Testes de jogo, desempenho, rede real e rollback completo permanecem pendentes.
- Integração bloqueada: Aether local diverge do arquivo Modrinth, seleção Fabric/Flywheel não resolvida e licenças/testes incompletos. Nenhum mod novo integrado; VeinMiner adicional rejeitado por duplicidade e Cape Provider continua excluído.
- Motor, payload Stability, versão instalada e canal permanecem 2.2.1 / 1.8 / stable. Nenhuma atualização publicada aos jogadores.

## v2.2.1 - Performance Lite

- Chunky 1.3.146 e Dynamic FPS 3.9.5 (Forge 1.20.1), fixados por versao, ID e hash do arquivo testado.
- Opcoes 1 e 12 conferem e instalam os dois mods; opcao 13 audita.
- Pre-geracao Chunky somente manual; sem alterar RAM, shaders, mundos ou configuracoes graficas.
- Stability R0-Residual preservada. Multiplayer remoto ainda em homologacao.
- Teste local: Chunky processou 4.225 chunks em 1m50s; Dynamic FPS ativo; salvamento normal. Autoteste Windows da nova integracao pendente.

## v2.2.0 - Stability Update

- R0: Just Enough Breeding 1.4.1, JEI preservado.
- R1/R2: cinco datapacks corrigidos.
- R3: 268 receitas condicionais/desativadas.
- R4: 16 recursos; Residual: sete tags.
- Aplicacao cumulativa na instancia selecionada, validacao de hashes e backups.
- World Host: teste remoto pendente; otimizacoes v2.3.0 ainda experimentais.

# Adventure+ 2.1.0 — World Host (em homologação)

- World Host 0.5.2 para Forge 1.20.1, fixado no Modrinth, com verificação SHA512 e ID Forge.
- Substitui Luna Minecraft, Essential, e4mc e e4all ativos por World Host; arquivos anteriores são movidos para backup, sem excluir os mundos.
- Preserva Netherite Tweaks Luna, Create Repair, Simple Voice Chat, shaders e regras do Crash Assistant.
- A opção 1 sincroniza a instância escolhida; a opção 12 também aplica a seleção de mods.
- Inclui autoteste de seleção de mods e mantém a correção dos resourcepacks da v2.0.1.
- Inicialização manual do World Host confirmada na instância Import2. Conexão entre jogadores, voz e mundos existentes ainda precisam ser homologados. Nenhuma mudança de autenticação.

# Adventure+ 2.0.1 — Resourcepack Fix

- Corrige nomes com colchetes na recuperacao dos pacotes Stay Clear e Climate Rivers Language Fix.
- Usa nome temporario seguro e copia literal, preservando a verificacao SHA1.
- Adiciona autoteste de regressao para caminhos com colchetes.
- Nenhuma alteracao na selecao de mods, shaders ou mundos.

# Adventure+ 2.0.0 — Online Edition

- Inicializador BAT permanente vinculado ao GitHub Releases.
- Verifica o SHA-256 publicado pelo GitHub, testa a estrutura e conserva a última cópia validada.
- Motor v1.8 preservado: BMC4 v63 HF, Forge 1.20.1, Create Repair, recuperação dos oito arquivos, três shaders e backups.
- Luna preservado; e4all e Essential não fazem parte da seleção.
- Atualização do instalador separada da sincronização do jogo (opção 1).
- Não adiciona mods experimentais de desempenho nesta versão.

A validação do pacote e autoteste não substituem testes de jogo e multiplayer.
