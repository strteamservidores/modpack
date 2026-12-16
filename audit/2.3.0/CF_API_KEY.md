# Obter e configurar CF_API_KEY localmente

Não colocar a chave no chat, Git, arquivos do projeto, .env, scripts ou comandos literais.
Não compartilhar captura da tela que mostra a variável. Este documento contém apenas
instruções; nenhuma chave foi solicitada, criada ou configurada pelo agente.

## Solicitação oficial

A [documentação do CurseForge](https://docs.curseforge.com/rest-api/) indica um
[formulário específico para serviços/ferramentas de terceiros](https://forms.monday.com/forms/dce5ccb7afda9a1c21dab1a1aa1d84eb?r=use1).
Esta auditoria de modpack não exige cadastrar um jogo próprio: usar a solicitação para
ferramenta de terceiros e descrever honestamente a finalidade. A concessão depende do
CurseForge; preencher o formulário não garante acesso imediato.

Descrição sugerida, ajustável ao que o formulário pedir:

> Auditoria local do modpack Adventure+ para Minecraft 1.20.1 Forge. Consultas somente
> de leitura para verificar identidade de projetos/arquivos, hashes oficiais e dependências,
> além dos metadados disponíveis para análise de licença. Sem espelho de downloads ou
> redistribuição não autorizada de JARs.

O [console oficial](https://console.curseforge.com/) é o local indicado pela documentação
para gestão/geração de chave. Seguir as orientações de aprovação/acesso fornecidas pelo
CurseForge. Não presumir nomes de telas internas que não foram verificados.
A autenticação usa o cabeçalho `x-api-key`; nunca colocar a chave em URL/query string.

## Windows: configuração persistente por usuário

1. Abrir o menu Iniciar e pesquisar **Editar variáveis de ambiente da sua conta**.
2. Em **Variáveis de usuário**, escolher **Novo**. Se já existir CF_API_KEY, editar essa entrada.
3. Nome: `CF_API_KEY`. No campo Valor, colar a chave obtida do CurseForge.
4. Confirmar as janelas com OK. Não fotografar nem compartilhar essa tela.
5. Limpar a área de transferência e, se estiver ativo, remover a chave do histórico
   da área de transferência (Win+V).
6. Fechar e reabrir o PowerShell e o Codex para que os novos processos herdem a variável.
   A configuração é do usuário; não requer variável de sistema nem privilégios de administrador.

Essa escolha não grava a chave no repositório nem no histórico de comandos. Variáveis
de ambiente persistentes são armazenadas no perfil do Windows e não são um cofre de
segredos: processos executados como o mesmo usuário podem ter acesso. Usar chave própria
para essa finalidade e revogar/substituir no CurseForge se houver exposição.

## Verificar presença sem mostrar o valor

Em um PowerShell novo, executar somente:

```powershell
if ([string]::IsNullOrWhiteSpace($env:CF_API_KEY)) {
    'CF_API_KEY ausente neste processo'
} else {
    'CF_API_KEY configurada; valor oculto'
}
```

Isso verifica presença, não validade. Não executar `echo $env:CF_API_KEY`, listagem completa
de variáveis, nem copiar a saída de um comando que exiba o segredo.

Quando estiver pronta, informar no chat apenas **“CF_API_KEY configurada”**.
A próxima verificação autorizada é uma consulta oficial de leitura ao arquivo Aether
6134920, projeto 255308, com registro de status/identidade/hash, sem registrar cabeçalhos.
Uma chave presente pode ainda ser inválida ou não ter acesso; Portão 0 só muda após a
validação oficial, conclusão do lock/licenças e atendimento dos demais requisitos.

## Remover quando não for mais necessária

Excluir a variável de usuário CF_API_KEY na mesma janela e reiniciar os aplicativos.
Isso remove a configuração local; revogação da credencial é feita separadamente no
serviço oficial. Nunca enviar a chave para pedir ajuda com um erro de autenticação.
