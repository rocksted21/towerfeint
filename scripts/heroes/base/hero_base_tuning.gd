extends Resource
class_name HeroBaseTuning
## hero_base_tuning.gd — A BASE DO HERÓI (2026-09-24): as 2 colunas de cada lado
## que a dock liberou viraram a casa dele (núcleo + herói + caldeirão) e o lugar
## do PREPARAR. Instância em res://tuning/hero_base_tuning.tres.
## ver docs/notas/heroes__base__hero_base.md#cabecalho

## A CHAVE: desligado = o herói volta a morar no cantinho antigo e o PREPARAR
## some. Só vale com o anel no tabuleiro ligado (com a dock, a base fica
## embaixo dela).
@export var enabled: bool = true
## CALDEIRÃO (2026-09-28): desligado = some a panela, o anel do PREPARAR e o
## PASSAR/ESPAÇO que abria ele. O herói segue morando na base. Código intacto.
## ver docs/notas/heroes__base__hero_prepare.md#caldeirao-desligado
@export var cauldron_enabled: bool = false

@export_group("Lugares")
## Casa do herói AZUL, em célula. O grid vai de 0 a 10: -1 e -2 são as duas
## colunas da base. O vermelho é o espelho (x vira COLS-1-x).
@export var home_cell: Vector2i = Vector2i(-1, 5)
## Onde o caldeirão fica (azul; vermelho espelhado). O herói mexe nele de casa.
@export var cauldron_cell: Vector2i = Vector2i(-2, 5)
## Quanto o herói DESCE, em pixel de mundo, quando está na casa: sem isso ele
## fica 16px acima do caldeirão (herói sobe 20 da célula, a panela só 4).
@export var home_draw_drop: float = 16.0
## CASA NO MEIO (2026-09-29): sem Forja, os DOIS heróis moram no vão dela, lado a
## lado; as colunas das bordas ficaram pras cartas. Desligada = volta a base na borda.
@export var home_in_center: bool = true
@export var center_home_cell: Vector2i = Vector2i(6, 1)
## Deslocamento de desenho em casa: o azul vai `x` pra esquerda, o vermelho pra direita.
@export var center_draw_offset: Vector2 = Vector2(22.0, 16.0)
## DUAS CASAS (2026-09-29): cada herói na SUA casa fixa — azul no vão de cima
## (`center_home_cell`), vermelho no vão de baixo. Desligada = os dois juntos no meio.
## ver docs/notas/heroes__base__hero_house.md
@export var split_homes: bool = true
@export var red_home_cell: Vector2i = Vector2i(6, 6)
## Deslocamento de desenho do herói na casa dele (herói à esquerda, casa à direita).
## Um por time: o corpo do herói sobe da célula, então espelhar não centraliza.
@export var split_draw_offset: Vector2 = Vector2(-18.0, 4.0)
@export var split_draw_offset_red: Vector2 = Vector2(-18.0, 36.0)

@export_group("Caldeirão")
## Arte do caldeirão. Provisória (a caldeirola do Infernal) até a arte da base.
@export var cauldron_texture: Texture2D
## Empurrão fino do desenho, em pixel de mundo.
@export var cauldron_offset: Vector2 = Vector2(0.0, -4.0)
## Bolhas enquanto há preparo no fogo — as duas bases veem, ninguém sabe O QUÊ.
@export var bubble_color: Color = Color(1.0, 0.78, 0.45, 1.0)
@export_range(1, 24, 1) var bubble_amount: int = 8
## Com o anel da base aberto a panela PULSA: brilho no topo (1 = nada) e ciclo.
@export_range(1.0, 3.0, 0.05) var highlight_strength: float = 1.7
@export_range(0.2, 3.0, 0.05) var highlight_seconds: float = 0.9

@export_group("PREPARAR")
## AFIAR: quantos PIPS da régua de recarga do INTERROMPER ele adianta (1 pip =
## 1 virada de recarga). Era +1 carga inteira: "tá apelona".
@export_range(0, 5, 1) var sharpen_pips: int = 1
@export var sharpen_cost: int = 0
## RECRUTAR: tropas extras (do arquétipo abaixo, do exército do herói) que saem
## da base junto com a leva seguinte.
@export_range(0, 4, 1) var recruit_count: int = 1
@export var recruit_slot: String = "melee_base"
@export_range(1, 4, 1) var recruit_level: int = 1
@export var recruit_cost: int = 0
## GUARDAR: juros sobre o ouro na conclusão da virada seguinte (antes da renda).
@export_range(0.0, 1.0, 0.05) var save_rate: float = 0.2
## Teto dos juros por preparo.
@export var save_cap: int = 10
@export var save_cost: int = 0

@export_group("Caldeirão +OURO")
## +OURO FIXO (2026-09-26): > 0 = o caldeirão só faz isto, enche a barra em
## `brew_seconds` e paga; nada anula. 0 = volta os três preparos de antes.
## ver docs/notas/heroes__base__hero_prepare.md#ouro-fixo
@export var fixed_gold: int = 5
@export_range(1.0, 30.0, 0.5, "suffix:s") var brew_seconds: float = 5.0
## Barra em cima da panela (pixel de mundo).
@export var brew_bar_size: Vector2 = Vector2(28.0, 6.0)
@export var brew_bar_offset: Vector2 = Vector2(0.0, -30.0)
@export var brew_bar_color: Color = Color(1.0, 0.83, 0.42)

@export_group("Aviso ao lado do herói")
## Enquanto o preparo está no fogo, SÓ o dono lê o que vem (o rival não).
## %d = quanto. Curto e grande (regra de ouro).
@export var notice_sharpen: String = "+%d RECARGA PROX. TURNO"
@export var notice_recruit: String = "+%d TROPA PROX. TURNO"
@export var notice_save: String = "+%d OURO PROX. TURNO"
@export_range(16, 28, 1) var notice_font_size: int = 18
## Distância do centro do herói até a caixa, em pixel de tela.
@export var notice_gap: float = 30.0
## Quanto tempo a caixa fica cheia depois de aparecer, e o fade de saída (seg).
@export_range(0.5, 15.0, 0.5) var notice_seconds: float = 4.0
@export_range(0.0, 3.0, 0.1) var notice_fade: float = 0.6

