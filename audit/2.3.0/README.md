# Adventure+ 2.3.0 — auditoria suspensa antes da integração

Data: 16/12/2026. Branch local: `feature/adventureplus-2.3.0-expansion`.
Base: `main` em `ca106bd0b3749fc32c3d0f063c274c2f540cca61`. A tag `v2.2.1`
aponta para `08fa0f66c53b435e413905b91fa62c3c56e9ff2f`; as árvores são idênticas
(`git diff v2.2.1 main --exit-code`, código 0).

**Bloqueado na Etapa 0. Nenhum candidato foi integrado, instalado ou publicado.**
O [checklist de Breno](CHECKLIST.md) define a ordem obrigatória das Fases 0–6 e seus
portões; todos seguem pendentes. version.json só muda após aprovação final explícita.
Os downloads de auditoria ficam somente em `dist/candidate-audit-only`, ignorado pelo Git.
`installer/version.json` continua `2.2.1 / 1.8 / stable`: não existe uma 2.3.0 homologada.
Nenhuma tag, release, push, alteração da main ou mensagem aos jogadores foi feita.

## Identidade e baseline

O ZIP do cache online foi validado com SHA256
`5B18474AEF5D7D113E88C96C3B4BFACA337C7AAC1D159B25CF9CDE1CAD016DE0`.
Seu `version.json` contém `2.2.1`, engine `1.8`, canal `stable`.
A [API GitHub](https://api.github.com/repos/strteamservidores/modpack/releases/tags/v2.2.1)
publica esse mesmo digest. Evidência: [baseline.json](evidence/baseline.json) e
[resposta de releases](evidence/github-releases.json).
O `AdventurePlus.zip` avulso em Downloads é a versão 2.0.0, hash
`3283AF6979FDFC0045A34983503BFC58501826868F08D604AB17706A86B0374B`; não foi usado.

O `current.json` real aponta para v2.2.1; o `previous.json` real aponta para v2.2.0.
O jogo está configurado para Minecraft 1.20.1 / Forge 47.4.20 no `mmc-pack.json`.
A origem da cópia é a instância Freesm `Minecraft-Friends-AdventurePlus-v1.4-Core-Import2`.
Foi criada uma **cópia de baseline**, não uma instalação limpa reproduzida pelo instalador.
Local: `dist/expansion-baseline/instance`. Não foi registrada no launcher nem iniciada.
Os 479 arquivos dos mundos originais foram conferidos antes/depois da cópia e na cópia;
todos os hashes coincidem. Manifesto completo privado em
`dist/expansion-baseline/snapshot-verification.json`; resumo versionado em `baseline.json`.

| Instância observada | JARs no diretório mods | JARs embutidos | Total físico |
|---|---:|---:|---:|
| Adventure+ Import2 | 396 | 391 | 787 |
| CurseForge BMC4 | 327 | 323 | 650 |
| CurseForge BMC4 (1) | 352 | 322 | 674 |
| CurseForge BMC4 (2) | 352 | 322 | 674 |

Incluem bibliotecas sem mod ID e ocorrências repetidas em arquivos distintos.
Não são contagens de mods efetivamente carregados. A modlist anterior de 397 inclui Forge.
[Inventário completo](evidence/inventory.json), [resumo BMC4](evidence/bmc4-summary.json)
e `bmc4-0.json` a `bmc4-2.json` registram nomes, hashes, IDs, versões,
dependências e mixins, inclusive JARs recursivos em `META-INF/jars` e `META-INF/jarjar`.
Os inventários completos das três instâncias CurseForge também estão em `dist/bmc4-inventory-*.json`.

Origem de cada JAR: [comparação de inventários locais](evidence/local-origin-comparison.json).
Presença no BMC4 local não comprova pertencimento à distribuição oficial.
O ZIP BMC4 em cache declara `v63hf`, Forge 47.4.20 e 433 registros no manifesto;
as instalações locais não contêm todos esses registros. Reinstalação limpa segue pendente.

## Decisões sobre o estado conhecido

| Item | Evidência e decisão para o baseline |
|---|---|
| Aether 1.5.2 | A API Modrinth [2411kUqF](https://api.modrinth.com/v2/version/2411kUqF) declara **forge e neoforge**. O JAR local declara `forge >=47.1.0`. Nome NeoForge sozinho não prova incompatibilidade. Porém, seu SHA1 `fb6af601028e399016271bc166fd1de888680de7` difere do Modrinth `e2fdd161f35ca1b6db774906e88e266d7f12eab6`. O cache CurseForge atribui o local a projeto 255308 / arquivo 6134920, com mesmo SHA1, mas isso ainda não foi confirmado pela API oficial. **Bloquear integração** até validar esse arquivo oficial e jogar no Aether na cópia. Não substituir o JAR. |
| Fabric Loader/API/Indigo | Duas cópias físicas do loader têm SHA256 idêntico `b3fe630604fbf72022ceff74d8420c1bd39f51b6cec760cb00185ab56fd98df7`. Fabric API está também embutida no txnilib; há versões divergentes de módulos. Forge/Connector/Forgified API fazem seleção em runtime; presença física não prova carregamento simultâneo. Preservar JARs e assinaturas. **Bloqueado** até conferir seleção e compatibilidade; não extrair/remover bibliotecas embutidas à mão. |
| Flywheel | Create 6.0.8 embute 1.0.5 (`dev.engine-room.flywheel:flywheel-forge-1.20.1`); Vanillin 1.1.3 embute 1.0.4 (`dev.engine-room.flywheel:forge`). As coordenadas são diferentes; não presumir deduplicação. O log lista 1.0.4. Manter os arquivos, bloquear expansão e resolver com build oficial compatível/ajuste documentado na cópia; testar Create/Vanillin após a decisão. |
| nitrogen_internals/aeroblender/spectrelib/puzzlesaccessapi/Curios/TRansition | Inventário confirma versões e hashes por proprietário, além de outras duplicatas. Há 59 IDs em mais de um caminho físico. Não apagar automaticamente: investigar seleção e requisitos por coordenada. Preservar o baseline e registrar qualquer futura troca com hash anterior e backup. |
| citadel/lionfishapi mixins | São **declarações repetidas**, não dois JSONs físicos iguais: Alex's Mobs referencia `citadel.mixins.json`, presente só no Citadel; Cataclysm referencia `lionfishapi.mixins.json`, presente só no LionfishAPI. Preservar bibliotecas e conferir inicialização/mixins na cópia. Não renomear nem remover configurações por essa observação. Há 67 nomes de JSONs fisicamente repetidos no inventário, em grande parte bibliotecas embutidas; comparar seleção runtime antes de atribuir conflito. |
| Renderização | Xenon 0.3.31 está presente e declara `xenon`, `embeddium 0.3.31` e `rubidium 0.7.1`. O log confirma Embeddium. **Não adicionar outro renderizador**. Hash de Xenon reconhecido na API Modrinth. Oculus/Dynamic Lights/Options API precisam de teste com essa base, não de instalação de Embeddium adicional. |
| Distraction Free Recipes / EMI | `distraction_free_recipes` 1.2.1 está presente; `emi` ausente. A API dessa build exige txnilib, e o TOML também não declara EMI como obrigatório. Não instalar EMI automaticamente (JEI já existe). Decisão preliminar: preservar baseline, verificar se fica inerte e se os mixins ignoram EMI ausente na cópia. Expandir só depois desse teste. |
| Builds com nomes de outras versões | API por hash confirma 1.20.1 para CrashExploitFixer, PacketFixer, ImmediatelyFast, Fast IP Ping e Pufferfish Biome Dither. Este último também declara `[1.19.2,1.20.4)` no TOML. Não substituir por causa do nome. Compatibilidade declarada não substitui regressão em jogo. |
| Hashes do lock | SHA256 local incluído nos 15 registros; SHA512 oficial Modrinth confirmado em 12. GeckoLib, Simple Voice Chat e ARACHNID não foram encontrados por hash no Modrinth. Todas as consultas CurseForge retornaram 403, inclusive as pesquisas dos candidatos. Portanto SHA1 oficial CurseForge, identidade projeto/arquivo e parte das licenças continuam pendentes. **Não considerar lock totalmente homologado.** |
| Custom LAN / java-ngrok | Embute `java-ngrok 2.3.0`; capacidade de túnel deve ser revisada. Não há evidência nesta auditoria de túnel ativo. Não executar esse recurso. Preservar até decidir remoção/conflito com World Host na cópia; não alterar a rede dos jogadores. |
| All The Leaks / gcpath | `gcpath-api`, `capture`, `protocol` 0.1.0-SNAPSHOT presentes, módulos `dev.gcpath.*`. Função e fluxo de dados não confirmados apenas por nome/manifesto. Dois erros de construtor do AllTheLeaks já existem no log. Revisar código oficial/configuração antes de declarar aprovado. |
| Bootstrap BAT | Sem assinatura; consulta `releases/latest`. Há verificação do digest SHA256 do GitHub, fallback para cache validado e recusa de hash diferente na mesma tag. Isso não fixa uma versão escolhida pelo usuário nem equivale a assinatura. Não usar para teste experimental/rollback enquanto conectado; usar pacote pinado local. Não foi modificado nem executado. |

## Limites da extração

Forge não declara necessariamente o lado global do mod no TOML: o campo `side` de
uma dependência não autoriza inferir client-only. O inventário marca isso como desconhecido;
os pareceres dos candidatos usam os campos client/server da API oficial.
Versões `${file.jarVersion}` são resolvidas pelo `Implementation-Version` quando disponível.
O scanner registra falhas de parse: BetterEnd e SpawnersPlus têm JSON com caracteres de
controle (fallback tolerante explicitamente marcado); Pack Analytics tem TOML NeoForge
com chave repetida. O TOML Forge legível não foi descartado. Bibliotecas sem descritor
ficam no inventário mesmo sem ID. Mixin declarado e arquivo físico são campos distintos.

## Pareceres e homologação

Os sete relatórios são: [Skin Restorer](mods/skin-restorer.md), [Naturalist](mods/naturalist.md),
[BetterF3](mods/betterf3.md), [ChatAnimation](mods/chatanimation.md),
[Simply Swords](mods/simply-swords.md), [VeinMiner](mods/veinminer.md) e
[Cape Provider](mods/cape-provider.md). A sétima entrada é Cape Provider, mantido excluído.
Veja a [matriz de entrega](MATRIZ.md), o [plano de homologação](HOMOLOGACAO.md)
e o [rollback](ROLLBACK.md).

O [lock-verification.json](evidence/lock-verification.json) separa hash local de validação
oficial. Os hashes acrescentados ao lock **não são ainda usados como nova política de
verificação pelo motor**; alterar downloads/repair e seus testes pertence à etapa de
integração, agora bloqueada. IDs, filenames, versões e URLs do lock não foram trocados.
Os novos campos completos de integração (side, dependencies, license,
redistributionAllowed etc.) não foram preenchidos com suposições para os mods antigos.

## Decisões e informações humanas necessárias

1. Breno: disponibilizar `CF_API_KEY` válida no ambiente local (não no chat nem no Git),
   ou obter evidências oficiais equivalentes. O coletor aceita essa variável, sem registrá-la.
   A [documentação oficial](https://docs.curseforge.com/rest-api/#authentication) exige chave;
   não foram usados proxies ou APIs alternativas para contornar o 403.
   [Instruções para solicitar e configurar a chave](CF_API_KEY.md).
2. Breno: confirmar Aether na cópia após validar o artefato CurseForge, incluindo portal,
   dimensão, retorno e salvamento; resolver os bloqueios de Fabric/Flywheel/EMI.
3. Concluído em 16/12/2026: Breno aprovou explicitamente neste chat o limite de 10%
   sustentado de regressão e o protocolo de medição. Não equivale à aprovação final.
4. Breno: decidir se aceita skins externas (Mojang/Ely.by/URL), testar World Host integrado
   e revisar Custom LAN/gcpath. Acordar com os amigos antes de liberar esses recursos.
5. Breno: obter licença exata aplicável ao Naturalist 4.0.3; confirmar termos da build
   escolhida de Simply Swords e a rota de manifesto oficial, sem embutir JAR no ZIP.
6. Breno: avaliar densidade de fauna e progressão/loot/combate de Simply Swords.
7. Breno + segundo jogador a designar: executar multiplayer em redes reais e voz.
8. Breno: aprovação final só depois da matriz concluída; nenhuma autorização de publicação
   está implícita nos pareceres estáticos. Uma exceção de baseline não deve apagar um bloqueio.

## Reproduzir a auditoria

Python 3.11+ e PowerShell 5.1. Executar na raiz, com o jogo fechado. Os scripts de scanner
apenas leem JARs; não executam classes. Respostas de API incluem URLs e instante UTC.

```powershell
python tools/audit_expansion.py '<instancia>\minecraft' audit/2.3.0/evidence/inventory.json
python tools/inventory_local_bmc4.py
python tools/query_expansion_apis.py
python tools/inspect_expansion_candidates.py
# Destino deve ser novo; o script se recusa a sobrescrever uma cópia anterior.
python tools/prepare_expansion_baseline.py '<AppData>\Local\MinecraftFriends' dist/novo-baseline
```

`summarize_expansion_evidence.py` usa a cópia em `dist/expansion-baseline`, gera o resumo
e acrescenta hashes locais ao lock. Revisar o diff antes de adotá-lo em outro baseline.
Logs completos e cópias de mundos ficam somente em `dist/`. Não publicar esses arquivos.
