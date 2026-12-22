extends Resource
class_name InfernalDragonBreathTuning
## infernal_dragon_breath_tuning.gd — tuning do ALCANCE VISUAL do sopro de
## dragão (ver infernal_dragon_breath.gd/_stretch_to_target), num Resource
## editável pelo Inspector (regra do projeto: valor de ajuste vira .tres).
## Instância padrão em res://tuning/infernal_dragon_breath_tuning.tres.
##
## BUG QUE ISTO CONSERTA (relatado pelo usuário 2026-09-05): "o range da
## torre é bem grande e está acertando os inimigos, e o fogo do disparo não
## está chegando visualmente até eles mas está causando o dano". As
## partículas do sopro estavam calibradas numa velocidade/amortecimento
## FIXOS, então paravam sempre à mesma distância (~56px com os números do
## Nivel1) — perto de 2 tiles, contra os 3 grids de alcance do arquétipo. O
## cone morria no meio do caminho e o inimigo levava dano de nada.
##
## A correção estica o jato até o alvo mexendo em velocidade E amortecimento
## JUNTOS, na mesma proporção. Isso é de propósito: com amortecimento linear,
## a distância percorrida vale v²/2d (escala junto com o fator) mas o tempo
## até parar vale v/d (NÃO muda). Ou seja, o sopro passa a chegar mais longe
## no MESMO tempo — o que mantém INFERNAL_DRAGON_BREATH_HIT_DELAY honesto e
## o cone não vira uma bolha lenta contra alvo distante.

## Quanto o jato passa ALÉM do alvo (1.0 = para exatamente em cima dele).
## Um tico a mais faz o fogo ENVOLVER o inimigo em vez de encostar a ponta
## nele e parar — encostar e parar lê como "não alcançou" mesmo quando
## alcançou.
##
## CORREÇÃO 2026-09-05 (usuário: "quando o inimigo está longe, o projétil
## acaba passando demais"): o excesso não era este número, era a referência
## de alcance estar medida na partícula ERRADA (ver _natural_reach). Como a
## conta é proporcional, o mesmo excesso de ~34% que passava despercebido a
## 30px virava 40px de sobra a 130px. Com a referência certa dá pra manter
## este valor perto de 1.0.
@export var reach_overshoot: float = 1.05

## O quanto o jato FECHA (vira uma lança de fogo em vez de um spray) quando
## precisa esticar. 0 = nunca fecha, 1 = todas as partículas viram cópias da
## mais rápida.
##
## Isto existe porque um emissor com faixa larga de velocidade tem um
## problema de leitura em alcance longo: a ponta chega no alvo mas o CORPO
## da chama fica lá atrás, e o que se vê é uma língua fina esticada com um
## bolo de fogo no começo — foi o "spray de fumaça" que você descreveu.
## Fechando a faixa, o fogo inteiro chega junto. De quebra é o que faz o
## sopro de longe LER como sopro de longe: perto ele esparrama, longe ele
## vira jato dirigido.
@export var jet_tighten_max: float = 0.75

## A partir de qual fator de esticamento o fechamento acima chega no máximo.
## 1.0 = o alcance calibrado na cena (nenhum fechamento); 2.0 = o dobro dele
## já fecha tudo o que jet_tighten_max permite, com o meio do caminho
## interpolado.
@export var jet_tighten_at_factor: float = 2.0

## Multiplicador de dano por PROXIMIDADE do alvo — DESLIGADO (1.0), e é essa
## a recomendação. Fica aqui porque o assunto surgiu (usuário 2026-09-05:
## "a não ser que quando o range esteja mais próximo o dano seja maior?").
##
## Por que eu não ligaria: esta torre é a metralhadora do Infernal (meio-dano
## em _infernal_imp_fire, cooldown de 0.54s) e o valor dela é varrer FILA. Um
## bônus por proximidade é uma regra que o jogador não consegue ler na tela
## — nada mostra que aquele tiro doeu mais — e premia ter UM inimigo perto em
## vez de vários no corredor, que é o contrário do que a torre existe pra
## fazer. Se for testar mesmo assim: 1.0 no alcance cheio, este valor colado
## na torre, interpolado no meio. Precisa de código em InfernalTower._
## infernal_imp_land pra sair do papel; hoje NADA lê este campo.
@export var point_blank_damage_multiplier: float = 1.0

## Piso do fator de esticamento — alvo colado na torre. Sem piso, um inimigo
## a 10px faria o sopro virar um bafo de nada. "Se tiver perto ela vai perto
## apenas" (pedido do usuário), mas ainda tem que parecer um sopro.
@export var reach_scale_min: float = 0.55

## Teto do fator — segurança contra alvo absurdamente longe (o cone vira uma
## linha reta cuspida a jato). 3.0 sobre os ~56px calibrados dá ~168px, mais
## que a diagonal do quadrado de 3 grids, então na prática o teto nunca
## morde no alcance real desta torre; ele existe pro dia em que alguém
## reusar esta cena com outro alcance.
@export var reach_scale_max: float = 3.0

## Teto de quanto a QUANTIDADE de partículas cresce junto com o alcance. Um
## jato duas vezes mais comprido com o mesmo número de partículas fica ralo,
## dá pra ver o fundo através dele. Só cresce (nunca encolhe): sopro curto
## continua com a densidade calibrada na cena, que já está boa.
@export var density_scale_max: float = 2.0
