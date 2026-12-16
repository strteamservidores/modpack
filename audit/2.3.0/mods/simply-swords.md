# Simply Swords

**Parecer: aguardar licença específica, balanceamento e baseline; não integrar.**
Projeto `bK3Ubu9p`, versão `OFYmngee`, `1.56.0-1.20.1`.
Arquivo `simplyswords-forge-1.56.0-1.20.1.jar`; mod ID `simplyswords`.

- Cliente e servidor required. API e TOML exigem Architectury e Cloth Config.
  TOML: Architectury >=5.12.42, Cloth Config >=11.1.106; instalados 9.2.14 e 11.1.136.
  Melhor manter as bibliotecas atuais. Better Combat é **opcional** na API, não será incluído
  como dependência automática. Se for desejado, exige nova auditoria e testes de animação.
- A estável mais recente consultada, 1.70.2 (`Na6e94J1`), foi inspecionada para comparação.
  Exige Architectury >=9.2.14, Fzzy Config >=0.6.6 e Simply Tooltips >=0.1 no cliente.
  Fzzy Config 0.7.7 já existe, mas Simply Tooltips não. Preferência preliminar por 1.56.0
  para evitar outra biblioteca e preservar o comportamento; não é alegação de estabilidade
  comprovada no pack. Comparação em `candidate-static-inspection-latest-comparison.json`.
- Licença da API é personalizada. A licença atual do repositório Timefall proíbe distribuição
  direta e permite modpacks via manifesto que baixa de Modrinth/CurseForge. Assim,
  `redistributionAllowed` para **JAR embutido = false** sem autorização escrita. Confirmar
  termos específicos aplicáveis à build 1.56.0 antes da decisão final. Não tratar permissão
  de manifesto como permissão de colocar JAR em AdventurePlus.zip.
- Não há Simply Swords nem Better Combat instalados. Há armas/habilidades de Iron's Spells,
  Cataclysm, Mowzie's, Aether e progressão Netherite Tweaks/Advanced Netherite. Potencial
  sobreposição de tier, dano, alcance, velocidade, loot e poderes; não foi provada quebra técnica.
- Antes de aprovar: tabelar armas por estágio, DPS com mesma armadura/alvo, alcance, cooldown,
  encantamentos e taxa de loot; conferir receitas/JEI e receitas que envolvam netherite.
  Testar escudo, ataques, habilidades e feitiços juntos. Manter itens/progressão existentes.
- Estático executado: hashes oficiais SHA1/SHA512 coincidem, SHA256 calculado e TOML/mixins
  extraídos em ambas as versões. Combate/loot/JEI e balanceamento: manual pendente, Breno.

Fonte: [API 1.56.0](https://api.modrinth.com/v2/version/OFYmngee),
[API 1.70.2](https://api.modrinth.com/v2/version/Na6e94J1),
[licença atual oficial](https://api.github.com/repos/Sweenus/SimplySwords/license).

## Arquivo conferido

[Download oficial registrado](https://cdn.modrinth.com/data/bK3Ubu9p/versions/OFYmngee/simplyswords-forge-1.56.0-1.20.1.jar). Inspeção privada, sem instalação.

- SHA256 local: `318f1c362b69db22324cc87307549643b795d7c57b652cebdc9d946f03a21c5f`
- SHA512 local e API: `c7ddb7612aa34a5b057d4108bcc9606c39b8b5554f56e26fefe098c6145b74006f9766df12b0eca4d7b7c1b0dad7ecad4ec86d218b31199d264d46f8069beb0b`
- SHA1 local e API: `ff801e939da0f9afc2d96cce4375d8c4bb368533`
