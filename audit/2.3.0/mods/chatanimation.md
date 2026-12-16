# ChatAnimation

**Parecer: elegível à homologação futura; integração bloqueada pelo baseline.**
Projeto de Ezzenix `DnNYdJsx`, versão `NO088RCu`, `1.3.6+forge-1.20.1`.
Arquivo `chatanimation-forge-1.3.6+mc1.20.1.jar`; mod ID `chatanimation`, versão TOML `1.3.6`.
Não confundir com a camada de compatibilidade VoiceMessages encontrada antes dele na busca.

- Cliente required, servidor unsupported na API. Sem dependência externa obrigatória na API;
  TOML exige Minecraft 1.20.1 e Forge. JAR inclui bibliotecas próprias, inventariadas.
- Licença MIT confirmada na API e no repositório oficial; preservar os avisos.
- Chat Heads 0.15.7, Longer Chat History 1.3 e No Chat Reports 2.2.3 já existem.
  Compartilham a tela/fluxo do chat, embora façam funções diferentes. Não há mod com ID
  `chatanimation` no baseline. A auditoria não encontrou prova de compatibilidade runtime.
- Testar cabeças, rolagem longa, abertura/fechamento rápido, histórico, comandos/tab,
  mensagens multilinha, indicadores de assinatura/No Chat Reports e entrada de visitante
  World Host. Comparar alinhamento e animações sem perder mensagens; conferir logs de mixin.
- Estático executado: hashes oficiais SHA1/SHA512 coincidem, SHA256 calculado e mixins lidos.
  Teste visual e multiplayer: manual pendente, Breno + segundo jogador a designar.

Fonte: [API da versão](https://api.modrinth.com/v2/version/NO088RCu),
[projeto e lado](https://api.modrinth.com/v2/project/DnNYdJsx).

## Arquivo conferido

[Download oficial registrado](https://cdn.modrinth.com/data/DnNYdJsx/versions/NO088RCu/chatanimation-forge-1.3.6%2Bmc1.20.1.jar). Inspeção privada, sem instalação.

- SHA256 local: `e2b5bd0a9eacd3e982d6bde3f6a48af8d0e129bcd53f04f90f9f9a510fd68c1f`
- SHA512 local e API: `ecb6d0b89da6f59a2bbce0cd36a738bf366af8f009bc85f4f653ea9eb55ffe5cea5e74254f7b1f4dd46d2fc03d06728b919e1b16767b2195b399d7b35cf6a8e7`
- SHA1 local e API: `4ba7e93d90c0de63f6765a667fa699ac6fa348d0`
