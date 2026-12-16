# VeinMiner (datapack)

**Decisão: não integrar um segundo sistema de mineração em cadeia.**
O baseline tem `veinmining-forge-1.5.0+1.20.1.jar`, mod ID `veinmining`, versão
`1.5.0+1.20.1`. Hash local reconhecido pela API oficial Modrinth, compatível com Forge e
Minecraft 1.20.1: [baseline-official-lookups.json](../evidence/baseline-official-lookups.json).
Permanece o sistema existente, sem alterar encantamentos ou configuração dos jogadores.

- Duplicidade funcional confirmada: a finalidade de mineração em cadeia já está atendida.
- Nenhum datapack novo foi baixado, instalado ou incorporado aos datapacks de estabilidade.
  Portanto não há nova disputa de tags/itens/ordem com R0–R4 nesta entrega.
- “VeinMiner” não identifica unicamente um datapack: a busca oficial devolveu vários projetos,
  inclusive formatos mod/plugin. Não assumir um projeto a partir do nome. Lado, licença,
  dependências e versão do datapack sugerido ficam **não aplicáveis à decisão de instalação**;
  nenhum candidato ambíguo foi pinado como se fosse o pretendido.
- A pesquisa à API CurseForge retornou 403. Resultado da busca Modrinth preservado em
  [candidate-veinminer.json](../evidence/candidate-veinminer.json), sem confundi-lo com o mod instalado.
- Teste executado: presença/ID/versão/hash e duplicidade estática. Teste funcional do sistema
  existente é parte da regressão manual de Breno, não condição para instalar outro.
