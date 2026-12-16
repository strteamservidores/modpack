# Naturalist

**Parecer: bloqueado por licença e baseline; fauna/desempenho não homologados.**
Projeto `F8BQNPWX`, versão `fapHaClR`, `4.0.3` para Forge 1.20.1.
Arquivo `naturalist-forge-4.0.3-1.20.1.jar`; mod ID `naturalist`.
A API marca `5.0pre2` como release, mas o nome indica prévia: não foi escolhida.
As builds 2.0.7–2.0.9 consultadas são beta. 4.0.3 é a candidata estável para esta análise.

- Cliente e servidor required. GeckoLib >=4.0.0; instalado 4.8.4. Não atualizar a biblioteca.
- Licença `LicenseRef-Custom`; o link do projeto para a licença Starfish não respondeu.
  A API GitHub retornou 404. `redistributionAllowed` permanece desconhecido: não embutir
  nem aprovar distribuição. Download para inspeção privada não equivale a permissão de redistribuir.
- Recursos da build incluem borboletas, mariposas, caracóis, lagartas, libélulas, vaga-lumes,
  três serpentes, urso, cervo, aves canoras, javali, elefante, girafa, hipopótamo, leão,
  rinoceronte, abutre, zebra, hiena, avestruz, cupim, jacaré, peixes, pato, tartaruga e lagarto.
  Há 35 chaves de entidade, incluindo a cauda de lagarto; isso não significa 35 espécies
  que nascem naturalmente. Lista e biome modifiers em [candidate-resources.json](../evidence/candidate-resources.json).
- Sobreposição provável de nichos e mob cap com Alex's Mobs 1.22.9; cervos/aves/animais de
  floresta podem também sobrepor Twilight Forest. Mowzie's tem encontros próprios;
  Biomes O' Plenty altera a distribuição de biomas/tags. Não foi demonstrado conflito de IDs.
  Não adicionar o addon de compatibilidade encontrado na busca sem auditoria própria.
- Testar nas cópias com mesma seed/rota, distâncias, dificuldade e horário: contar entidades
  por tipo e bioma a cada 30s durante 10min, após 5min de aquecimento, três repetições.
  Comparar densidade, mob cap, RAM, FPS p50/1% low e MSPT p50/p95 com a 2.2.1.
  Verificar eventos de spawn em BOP e dimensões sem presumir que fauna deveria aparecer nelas.
- Estático executado: hashes oficiais SHA1/SHA512 coincidem; SHA256 e metadados extraídos.
  Spawn, densidade e desempenho: manual pendente, Breno.

Fonte: [API da versão](https://api.modrinth.com/v2/version/fapHaClR),
[projeto/licença](https://api.modrinth.com/v2/project/F8BQNPWX).

## Arquivo conferido

[Download oficial registrado](https://cdn.modrinth.com/data/F8BQNPWX/versions/fapHaClR/naturalist-forge-4.0.3-1.20.1.jar). Inspeção privada, sem instalação.

- SHA256 local: `40110a85093a08d94752f0d9e47af0109be2a1f9b66f5dd25ee4df07468bfe62`
- SHA512 local e API: `c808f30ba302f8f2404506088d2d54f33a4fecd67c6c1f325d99773c2c99d1c0c74c0b94be58ab0e6a95953330245d6ca5bbd18f9b5418428e85b702f431567f`
- SHA1 local e API: `233106b2b15b2bbb27df6c78cc8369c0f89d4df7`
