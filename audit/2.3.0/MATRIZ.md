# Matriz de entrega — integração bloqueada

As versões abaixo são candidatas auditadas, não uma seleção instalada ou homologada.
Os cinco JARs candidatos tiveram download privado, inspeção e hashes comparados à API.
Nenhum teste estático foi contado como teste de jogo. Lado consta nos pareceres individuais.

| Mod | Versão | Mod ID | Dependências | Duplicidade | Compatibilidade | Resultado dos testes | Decisão final |
|---|---|---|---|---|---|---|---|
| Skin Restorer | 2.11.1+1.20-forge | skinrestorer | Forge; sem nova lib obrigatória | SkinLayers3D tem função visual distinta | API Forge 1.20.1; servidor integrado/World Host pendente | Hash e TOML OK; skins/rede pendentes | Não integrar agora; candidato a homologação após baseline |
| Naturalist | 4.0.3 | naturalist | GeckoLib >=4.0.0; existente 4.8.4 | Nichos/spawn com Alex's Mobs, Twilight Forest; biomas BOP | API Forge 1.20.1; licença não confirmada | Hash/TOML/recursos OK; spawn/FPS/MSPT pendentes | Bloqueado por licença e baseline |
| BetterF3 | 7.0.2 | betterf3 | Cloth Config >=11.0.0; existente 11.1.136 | Sem substituto direto identificado; conferir overlays | Client-only oficial; atalhos/Spark/Does It Tick? pendentes | Hash/TOML OK; HUD pendente | Não integrar agora; candidato a homologação após baseline |
| ChatAnimation | 1.3.6+forge-1.20.1 | chatanimation | Sem nova lib externa obrigatória | Área do chat com Chat Heads/Longer Chat History/No Chat Reports | Client-only oficial; mixins visuais pendentes | Hash/TOML OK; chat em jogo pendente | Não integrar agora; candidato a homologação após baseline |
| Simply Swords | 1.56.0-1.20.1 | simplyswords | Architectury >=5.12.42 e Cloth >=11.1.106, já presentes; Better Combat opcional | Armas/loot/progressão com Iron's Spells, Cataclysm, Mowzie's, Aether e netherite | API Forge 1.20.1; balanceamento/termos da build pendentes | Hash/TOML OK; combate/JEI pendentes | Aguardar; JAR embutido vedado sem permissão; manifesto sujeito a termos |
| VeinMiner datapack | Não selecionada | Não aplicável | Não aplicável | Vein Mining 1.5.0+1.20.1 já atende à função | Segundo sistema desnecessário | Duplicidade estática confirmada | Não integrar outro sistema |
| Cape Provider | Sem build Forge 1.20.1 na consulta | Não fixado para build | Não aplicável | Ausente nos inventários locais | Compatibilidade exigida não comprovada | API sem build; presença local conferida | Permanece excluído |

## Testes executados e evidências

| Verificação | Resultado | Evidência |
|---|---|---|
| Identidade ZIP 2.2.1 / engine 1.8 / stable | Hash e versão coincidem com esperado e digest GitHub | [baseline.json](evidence/baseline.json), [API releases](evidence/github-releases.json) |
| Branch, tags e árvores main/v2.2.1 | Branch experimental local; tags existentes v2.0.0, v2.0.1, v2.2.0, v2.2.1; árvores idênticas | [repository.txt](evidence/repository.txt) |
| Inventário recursivo Adventure+/BMC4 | 787/650/674/674 ocorrências físicas, incluindo JARs embutidos | [inventory.json](evidence/inventory.json), [bmc4-summary.json](evidence/bmc4-summary.json) |
| APIs e hashes de candidatos | 5 JARs conferidos por SHA1/SHA512 oficiais, SHA256 calculado; só inspeção privada | [candidate-static-inspection.json](evidence/candidate-static-inspection.json) |
| Lock baseline | 15 SHA256 locais; 12 SHA512 oficiais; CF 403 permanece bloqueio | [lock-verification.json](evidence/lock-verification.json) |
| Autoteste motor 1.8 e Stability | Código 0; 15 registros, seleção de multiplayer, Performance Lite, recursos com colchetes e payload/sintaxe | [installer-selftest.txt](evidence/installer-selftest.txt) |
| Preservação estática | 15 JARs críticos presentes com mesmo hash na cópia; R0 e datapacks registrados; motor/payload sem alteração | [preservation.json](evidence/preservation.json) |
| Integridade dos mundos na cópia | 479 arquivos iguais antes/depois/na cópia; nenhum original modificado | [baseline.json](evidence/baseline.json); manifesto privado em dist |
| Rollback offline cache/instalador | ZIP 2.2.1 preservado, current restaurado byte a byte, instalador extraído idêntico | [ROLLBACK.md](ROLLBACK.md), [baseline.json](evidence/baseline.json) |
| Logs preexistentes | latest.log: 6.461 linhas, 405 ERROR/FATAL, 160 avisos/erros de mixin; debug.log: 55.832 linhas, mesmas contagens. Não somar logs como eventos únicos. Nenhum crash-report presente na pasta observada | [baseline.json](evidence/baseline.json); logs integrais privados em dist/baseline-private-logs |

`latest.log` SHA256: `068d433aa58ec12c58ecbf4c1c981b1bf2362e1872b93c26deebf966cd1f412b`.
`debug.log` SHA256: `d0b50375d053212d8beac4edf1ea615ebd2af9fe6d0f46bdcbcc32936c9cbe3c`.
São logs de 15/12, coletados em 16/12, e não novas execuções nesta branch.
RAM, FPS e MSPT nos cenários fixos: **não medidos**. Valores no JSON são `null`.

Os 405 erros antigos estão agrupados por logger no baseline: 363 de Worlds Together,
9 ForgeHooks, 5 FancyMenu/resource index, 4 ModernFix, 3 Pack Analytics, 3 EMF,
2 de cada Moonlight/Patchouli/AllTheLeaks/Every Compat/aq-zeta/TagLoader e ocorrências
unitárias nos demais loggers listados. Há erros de recursos/receitas/tags já anteriores;
eles não autorizam tolerar erros novos de um candidato. Conservar logs integrais para comparação.

## Testes manuais pendentes

| Teste | Responsável | Condição/evidência a produzir |
|---|---|---|
| Validar Aether e seleção Fabric/Flywheel; EMI ausente | Breno | CF oficial, jogo na cópia, logs e procedimento de resolução; antes de integrar |
| Baseline RAM/FPS/MSPT e spawn | Breno | Protocolo dos quatro cenários em [HOMOLOGACAO.md](HOMOLOGACAO.md), valores antes/depois |
| Instalação limpa 2.2.1 e depois candidata | Breno | Nova instância, inventários/receipts/logs; cópia de arquivos não substitui instalação |
| Atualização 2.2.1 → candidata | Breno | Somente cópia; hash anterior de cada troca e backups |
| Reexecução duas vezes / reparação | Breno | Inventários iguais; remover JAR na cópia e reparar ao hash pinado |
| Boot e mundo novo/existente copiado | Breno | Logs completos e hashes dos originais antes/depois; zero crash novo |
| JEI, itens, armas, habilidades e encantamentos | Breno | Candidatos aprovados + regressão Iron's Spells/Create/Lootr/PlayerRevive |
| Naturalist | Breno | Licença primeiro; contagem de spawn por tipo/bioma + densidade, RAM/FPS/MSPT |
| Skins, HUD F3 e animações do chat | Breno | Servidor integrado, visuais, atalhos, reconexão e serviços externos |
| World Host e Simple Voice Chat | Breno + segundo jogador a designar | Duas redes reais, portas/protocolo, voz bilateral e saída/reentrada do host |
| Regressão R0–R4/Residual/Performance Lite/Create Repair | Breno | Mesmas rotas de teste; logs sem novos erros/datapacks/mixins e funcionalidades preservadas |
| Rollback completo do jogo após atualização | Breno | Restaurar snapshot pinado e estado online correto; abrir mundo da cópia e repetir testes |
| Ausência de Cape Provider em BMC4 oficial completo | Breno | Resolver arquivos ausentes/consulta CF; inventários locais já negativos |

Não houve teste de multiplayer nem lançamento do jogo. Portas/FPS/MSPT não foram inventados.
As Etapas 2 e 3 ficam suspensas. Nenhum item “pendente” foi convertido em aprovação.
