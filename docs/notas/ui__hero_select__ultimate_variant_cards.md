# Notas de `scripts/ui/hero_select/ultimate_variant_cards.gd`

<a id="cabecalho"></a>
## `cabecalho`

Os cartões de VARIANTE do ultimate, dentro da janela de BUILDS (2026-09-21,
pedido do usuário: *"falta habilitar os ultimates lá em BUILDS, arrume isso"*).

A divisão é a mesma das torres: **SKINS é a loja** (onde se compra), **BUILDS
é o loadout** (onde se monta o que vai pra partida). A linha de cima escolhe
QUAL golpe o herói leva; estes cartões escolhem COMO ele entra — a entrada
normal (PADRÃO) ou um dos itens: MAESTRO, ATIRADOR, SAQUE.

Só aparecem os que o jogador TEM, e enquanto
`UltimateSkinCatalog.FREE_UNLOCK` estiver ligado isso é todo mundo (ver
`data__ultimate_skin_catalog.md#liberados`). Herói com só a variante padrão
não ganha cartão nenhum — a lista some em vez de mostrar um card sozinho.

A descrição de cada um é a frase curta do catálogo ("TOMA A TORRE", "ROUBA O
OURO"): o jogador precisa do VERBO, não da receita.

<a id="dois-selos"></a>
## Por que o cartão do golpe perdeu o selo

Primeiro olhar do usuário na lista pronta (2026-09-21): *"que isso, PADRÃO?
NOITE DE SANGUE? por que tem duas equipadas?"*.

Eram duas perguntas diferentes na mesma tela:

1. **Dois selos EQUIPADO.** Um era do GOLPE (NOITE DE SANGUE), outro da
   VARIANTE (MAESTRO). Hoje cada herói tem UM golpe só, então aquele cartão
   não expressa escolha nenhuma — é o nome do ultimate dele. Agora o selo do
   golpe só aparece quando há **mais de um golpe liberado**; fora isso, quem
   carrega o selo é a variante, que é a escolha de verdade.
2. **"PADRÃO" sozinho não dizia nada** ao lado de um nome próprio, e o
   usuário cortou o nome ("coisa feia"). Virou **GUERREIRO** — um papel, como
   MAESTRO e ATIRADOR — com o verbo **HERÓI EM CAMPO** embaixo.

Na segunda passada o cartão do golpe saiu de vez quando há um golpe só: sem
escolha, ele era um botão que não fazia nada. Slot TRAVADO continua na lista —
aquilo é promessa de progressão, não botão.
