# Rollback pinado para a 2.2.1

**Executado: restauração offline do cache e dos arquivos do instalador.**
**Pendente: rollback completo do jogo após uma integração e validação em jogo.**
Não foi feito upgrade nesta rodada; portanto não existe uma atualização 2.3.0 cujo rollback
de mods/mundo possa ser declarado homologado.

## Cópia preservada

`dist/expansion-baseline/rollback/AdventurePlus.zip`, SHA256
`5B18474AEF5D7D113E88C96C3B4BFACA337C7AAC1D159B25CF9CDE1CAD016DE0`.
`dist/expansion-baseline/installer-2.2.1` contém a extração original conferida.
`dist/expansion-baseline/instance` contém mods/configurações/recursos e cópias dos mundos.
Não apagar esses arquivos até a aprovação final. Não anexar mundos ou JARs ao GitHub.

O `baseline-current.json` preserva byte a byte o current anterior à futura atualização,
que é v2.2.1. O `original-previous.json` preserva o previous encontrado hoje, v2.2.0.
**Não restaurar cegamente o previous de hoje para voltar à 2.2.1**, pois ele aponta para 2.2.0.

## Procedimento na instância de homologação

1. Fechar Minecraft/launcher e preservar a cópia que falhou para diagnóstico. Não tocar
   instância de produção nem mundos originais.
2. Conferir o SHA256 do ZIP pinado acima; abortar se divergir. Não usar arquivo de mesmo
   nome em Downloads nem baixar latest esperando obter a 2.2.1.
3. Criar diretório vazio e extrair novamente o ZIP; conferir `version.json` como 2.2.1,
   engine 1.8, canal stable. Reinstalar/reexecutar esse instalador local somente apontando
   para a instância de teste. Para rollback exato dos JARs/configs, restaurar o snapshot
   inteiro em uma nova cópia, sem mesclar mods da candidata com os antigos. A instalação
   2.2.1 isolada não garante remoção de todo mod adicionado posteriormente.
4. Restaurar mundos do snapshot anterior à atualização na nova cópia. Um mundo salvo com
   conteúdo novo não deve ser reaberto diretamente em versão antiga.
5. No estado **de teste** do bootstrap, preservar current e restaurar o current pré-upgrade
   a partir de `baseline-current.json`; manter também o ZIP de cache com nome
   `v2.2.1-<SHA256>.zip` e conferir o hash. Se previous existir e apontar comprovadamente
   para v2.2.1 com esse hash, ele também pode servir. Usar o estado correto por conteúdo,
   não somente pelo nome previous.json. Não sobrescrever o estado online real sem backup.
6. Iniciar o instalador local pinado e, após desbloqueio do baseline, testar a cópia em jogo:
   inicialização, mundos, Create/Iron's Spells/PlayerRevive/Lootr, World Host/voz e logs.
   Comparar mods/configs com manifestos anteriores e hashes dos mundos originais.
   O bootstrap conectado pode voltar a oferecer uma release mais nova; não o usar como
   mecanismo pinado de rollback.

## Evidência do ensaio realizado

`tools/prepare_expansion_baseline.py` criou um diretório separado de rollback,
salvou o current 2.2.1 como previous de uma atualização **simulada**, escreveu um current
fictício de teste e restaurou o anterior. O current final é idêntico byte a byte ao capturado.
Reextraiu o ZIP preservado e comparou SHA256 de todos os arquivos extraídos com a extração
inicial: igualdade total. Também comparou os 479 arquivos de mundos antes/depois/na cópia.
O fictício não é uma release, um instalador novo nem um upgrade real de mods.

Resumo em [baseline.json](evidence/baseline.json); evidência por arquivo em
`dist/expansion-baseline/snapshot-verification.json`. Nenhum bootstrap real foi executado,
nenhum current/previous real foi alterado e nenhum mundo original foi aberto/escrito.
