# Skin Restorer

**Parecer: elegível à homologação futura; integração bloqueada pelo baseline.**
Projeto escolhido: SkinRestorer de Suiranoil/Lionarius, não o plugin Bukkit SkinsRestorer.
API Modrinth: projeto `ghrZDhGW`, versão `1Z5DYMhm`, `2.11.1+1.20-forge`.
Arquivo oficial `skinrestorer-2.11.1+1.20-forge.jar`; mod ID `skinrestorer`.

- Lado oficial: cliente unsupported, servidor required. Isso significa execução no servidor,
  não incompatibilidade com qualquer cliente que receba as skins.
- TOML: Forge >=46.0.1; Minecraft [1.20,1.20.1]. Sem nova biblioteca obrigatória na API.
- Licença MIT na API e no repositório oficial: redistribuição condicionada à preservação dos
  avisos. Preferir manifesto/download oficial; nenhum JAR integra esta entrega.
- Skins vêm de serviços externos: Mojang, Ely.by ou URL indicada. Documentar esse tráfego
  aos amigos antes de liberar. Não alterar autenticação para testar o mod.
- Não há outro restaurador com esse ID na instância. SkinLayers3D altera apresentação,
  não substitui a restauração; launchers que sobrescrevem o sistema de skins podem conflitar.
- World Host usa o servidor integrado do cliente host. O projeto declara suporte singleplayer,
  mas isso não comprova World Host: testar host, visitante, reconexão, troca de skin, fallback
  offline e comportamento ao fechar o host; observar também PlayerRevive e SkinLayers3D.
- Estático executado: download privado, SHA1/SHA512 da API coincidentes, SHA256 calculado,
  ID/dependências/mixin extraídos. Jogo, servidor integrado e rede real: manual pendente,
  Breno + segundo jogador a designar.

Fonte: [API da versão](https://api.modrinth.com/v2/version/1Z5DYMhm),
[projeto e campos de lado](https://api.modrinth.com/v2/project/ghrZDhGW).
Evidência completa: [inspeção estática](../evidence/candidate-static-inspection.json),
[licença consultada](../evidence/license-skinrestorer.json).

## Arquivo conferido

[Download oficial registrado](https://cdn.modrinth.com/data/ghrZDhGW/versions/1Z5DYMhm/skinrestorer-2.11.1%2B1.20-forge.jar). Inspeção privada, sem instalação.

- SHA256 local: `4388fdf3c2f2597cea3cde483164f389ce9701a4f27aac760f0e4e5a663038fc`
- SHA512 local e API: `1f7f4f9b5583c44905c0b8576640525cebef1e0c3b6056057ba0cc84e212d447eb4aabedcba30b97854fbb74c2f8da336cf95e0ac9c878bf08eebf09dd98a93f`
- SHA1 local e API: `4ddcb28d5ce8c907a6760c7d51ee8611e46f091b`
