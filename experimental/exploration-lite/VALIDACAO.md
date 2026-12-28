# Validação do instalador 2.3.0-rc.2

- Detecção sem interface de pastas testada com pasta oculta, minecraft/.minecraft,
  caminhos com espaços, pasta personalizada em InstanceDir e instância não relacionada.
- Uma instância compatível é escolhida sem entrada do usuário. Havendo várias,
  seleção por número e endereço colado foram testados; execução não interativa
  ambígua é recusada.
- Download automático real de 386.873.760 bytes da CDN oficial do CurseForge pelo
  Windows PowerShell concluído, com SHA-256 igual ao ARACHNID utilizado na rc.1.
- ZIP extraído testado de ponta a ponta com detecção automática, downloads do
  Modrinth e preparação de cópia com todos os 387 hashes conferidos.
- Reexecução escolheu a Lite já pronta e não modificou os hashes de mundos,
  configurações ou opções. Distância personalizada de renderização 6 foi preservada.
- Todos os mods, mundos e configurações originais permaneceram idênticos por hash.
- BAT final extraído do ZIP executado pelo CMD com sucesso. Conferência SHA-256 e
  SHA-512 usa as bibliotecas .NET do Windows, sem depender do comando Get-FileHash;
  interoperabilidade com os hashes oficiais do Modrinth verificada também pelo CMD.
- Os 387 JARs da seleção final são exatamente iguais aos da rc.1. Não houve
  alteração de gameplay, rede ou motor estável. Não foi necessário repetir o
  teste do jogo para uma alteração exclusivamente no instalador.

## Histórico: validação local do conteúdo da 2.3.0-rc.1

Pré-release autorizada por Breno para teste com os amigos em 27/12/2026.
Não constitui homologação estável nem medição comparativa completa de desempenho.

## Executado

- Download do ARACHNID 2.5.1 pelo botão do arquivo oficial 10531087, projeto 1822109.
  SHA-256 local: `22733e5ae0feb157fb0bfba6ad312a6e9ffe9e1b23319fd44bee3758c74b09d1`.
  A comparação pela API foi dispensada expressamente pelo Breno após HTTP 403.
- Fix 0.2.0 compilado para Java 17, restrito exatamente à versão 2.5.1.
- Cinco transformadores aplicados às classes reais, com 16 intervenções; análise
  de pilha ASM e validação das assinaturas/campos usados por reflexão.
- Testes de limite de grupo, seleção de um jogador, alcance, colisão nos saltos,
  passagem livre e ataques com/sem visão. Assinatura de método alterada é recusada.
- Metadados e integridade do JAR validados. Stubs/testes não são empacotados no mod.
- Inicialização pelo Prism, abertura e salvamento da cópia de Os Noias sem crash.
  Logs confirmam as cinco partes do fix aplicadas.
- Evento manual #19: duas Wolf Spiders apareceram a **103 blocos** do jogador,
  sem mensagem de falha dos hooks de spawn. Isso não testa todos os tipos de criatura.
- Observação local em floresta com chuva: 60 FPS com limite de 60; Spark às 19:26:12
  mostrou 20 TPS nas janelas de 5 s, 10 s, 1 min e 5 min. Último minuto: MSPT
  mínimo/mediana/p95/máximo = **4,9 / 6,5 / 8,1 / 12,5 ms**.
  Resolução da janela: 854×480; shaders desligados; não extrapolar para tela cheia.
- Logs finais: **383 ERROR e 0 FATAL em cada log**, sem somar latest.log e debug.log.
  Sem crash report e sem VerifyError/NoSuchMethodError/NoSuchFieldError ou falha
  registrada dos hooks. Permanecem mensagens da base, incluindo a leitura de
  fabric.mod.json em JARs Forge e erro de rede do PackAnalytics ao encerrar.
- Pacote final testado a partir do ZIP extraído: criou outra instância, copiou os
  mundos e verificou **todos os 387 hashes de JARs esperados**. Uma segunda execução
  com o mesmo destino foi recusada sem sobrescrevê-lo.
- Hashes dos mods, configurações e todos os mundos da Import2 original permaneceram
  idênticos ao manifesto anterior aos testes. O mundo usado para o evento foi
  preservado privadamente; a cópia jogável foi restaurada ao estado pré-evento.

Saída do autoteste do motor preservado:

```text
STABILITY SELFTEST OK: payload e sintaxe.
AUTOTESTE BMC4 OK: nomes com colchetes e SHA1.
AUTOTESTE MULTIPLAYER OK: World Host, Luna e preservacao Netherite Tweaks.
AUTOTESTE PERFORMANCE OK: Chunky e Dynamic FPS.
AUTOTESTE TOML OK: ID Forge e dependencias com comentarios inline.
AUTOTESTE OK: 15 registros individuais; correspondencia exata e duplicidade conferidas.
```

Sintaxe PowerShell do instalador separado e scripts do motor: passou.
O motor estável e seu lock não foram alterados para esta pré-release separada.

## Testes de vocês

Breno e os dois amigos: Hamachi real, voz, correr juntos por terreno já conhecido
e terreno novo, reconexão, mochila com itens e salvamento. O teste automático de
agendamento foi iniciado, mas não houve evidência suficiente para certificar a
execução natural de eventos; confirmar em gameplay. Combate, paredes, saltos,
Titanoboa, pets e limite de grupos com três jogadores continuam pendentes.

Não foi executado o protocolo completo de três repetições por cenário nem
demonstrado ganho percentual ou conformidade ao limite de regressão de 10%.
Esta pré-release não declara resolvido o problema de visitantes caindo no limbo.
