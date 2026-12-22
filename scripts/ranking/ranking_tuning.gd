extends Resource
class_name RankingTuning
## ranking_tuning.gd — números e chaves do RANKING online (LootLocker),
## editável em res://tuning/ranking_tuning.tres.
## ver docs/notas/ranking__ranking.md#cabecalho

## Chave do jogo no painel do LootLocker (Settings > API Keys). Vazia = ranking
## desligado: nada vai pra rede e a tela mostra só o que está salvo no aparelho.
@export var game_key: String = ""
## Chave (não o número) do leaderboard do tipo PLAYER criado no painel.
@export var leaderboard_key: String = "ranking_pontos"
@export var base_url: String = "https://api.lootlocker.io"
@export var game_version: String = "1.0.0"

@export_group("Conta")
## Id do cliente OAuth do tipo WEB no Google Cloud (é o "Web client ID" mesmo,
## inclusive no Android — é ele que o Credential Manager pede).
## ver docs/notas/account__account.md#google-web-client-id
@export var google_web_client_id: String = ""

## CONTA POR E-MAIL (White Label do LootLocker). A domain key sai do console do
## LootLocker, em Settings -> API keys; ela NÃO é a game_key. Vazia = o botão
## de e-mail nem aparece. ver docs/notas/account__doors.md#email
@export var white_label_domain_key: String = ""

## DIAGNÓSTICO (2026-09-22): pula as duas portas do One Tap e vai direto no
## botão do Google. Existe porque as duas primeiras recusam com "10:
## Developer console is not set up correctly" — e a suspeita é que elas deixem
## o Credential Manager num estado ruim para a terceira, que é a única que
## chega a mostrar a janela de contas.
## ver docs/notas/account__doors.md#porta-unica
@export var google_solo_button: bool = false
## Liga o modo de desenvolvimento do LootLocker nas sessões.
@export var development_mode: bool = true

@export_group("Pontos")
## Pontos de quem nunca jogou uma partida ranqueada.
@export var start_points: int = 0
@export var win_points: int = 25
@export var loss_points: int = 20
## Pontuação nunca cai abaixo disto.
@export var floor_points: int = 0
## De quantos em quantos pontos de DIFERENÇA o valor da partida muda em 1.
## ver docs/notas/ranking__ranking.md#forca-do-rival
@export_range(10, 200) var strength_step: int = 40
## Teto do ajuste, pros dois lados.
@export_range(0, 50) var strength_max: int = 15

@export_group("Faixas")
## As faixas, da mais baixa pra mais alta.
@export var tier_names: PackedStringArray = ["PEDRA", "BRONZE", "FERRO", "OURO", "RUBI", "MESTRE"]
## Onde cada faixa COMEÇA — e o PISO dela: dentro da faixa, perder nunca leva
## pra baixo deste número. ver docs/notas/ranking__ranking.md#piso
@export var tier_floors: PackedInt32Array = [0, 300, 600, 900, 1200, 1500]

@export_group("Tela")
## Quantos nomes a tela de ranking pede.
@export var top_count: int = 50
@export var request_timeout_seconds: float = 8.0
