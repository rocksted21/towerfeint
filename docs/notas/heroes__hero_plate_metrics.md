# Notas de `scripts/heroes/hero_plate_metrics.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_plate_metrics.gd — QUANTO ESPAÇO A PLACA DO HERÓI OCUPA (2026-09-07).

A conta de altura da placa (ver hero_nameplate_layer.gd) deixou de ser
assunto só de quem desenha: quem decide ONDE O HERÓI PARA (ver
scripts/rituals/ritual_column.gd) precisa da mesma régua ANTES de o nó de
placa existir — é ela que diz se a placa caberia na tela naquela fileira.

Arquivo próprio, e não uma estática dentro da camada de placa, por causa do
ciclo: a camada de placa consulta a coluna do ritual (pra não nascer cortada
na borda de cima) e a coluna consulta a placa (pra saber a altura dela). Dois
arquivos que se preloadam é justamente onde o carregador do GDScript tropeça
— mesma armadilha anotada em cancel_strike.gd. Com a régua num terceiro
arquivo, ninguém aponta de volta pra ninguém.

Nada aqui desenha: é aritmética sobre HeroNameplateTuning + o estado da
partida.
```

<a id="hero-center-y"></a>
## `hero_center_y`

```
Centro do DESENHO do herói (não o centro da célula) parado em `cell`.
O levante global entra aqui pela MESMA função que o desenho usa
(HeroMotion.lift) — esta régua decide em que fileira o herói pode parar, e
uma régua 8px fora do que aparece na tela é uma régua que mente.
```

<a id="info-reach"></a>
## `info_reach`

```
Do CENTRO do sprite até o topo da PLAQUINHA — a altura que precisa MESMO
caber na tela. É esta que decide se uma fileira serve pro herói parar (ver
RitualColumn.hero_span): o nome acima dela é enfeite, e ele já se recolhe
sozinho enquanto o herói age (ver hero_nameplate_fold.gd).
```

<a id="plate-half-width"></a>
## `plate_half_width`

```
Meia-largura da PLAQUINHA daquele herói, em pixels de mundo — o que ela
ocupa de verdade na tela agora, com o ouro que ele tem e as cargas que o
sistema mostra. Serve pra saber se duas placas vão se cobrir (ver
RitualColumn.plate_shove).
```

<a id="bloco-5"></a>
## `bloco-5`

```
MUDOU DE ENDEREÇO (2026-09-08). Esta função responde só pela LINHA
HORIZONTAL acima da cabeça — o layout original. Os outros dois desenhos
não passam por aqui, e enquanto um deles estiver no ar a linha some junto
com o AR que ela reservava acima do herói (o que, de quebra, devolve pro
herói fileiras que a altura da placa condenava — ver
RitualColumn.hero_span):
  • strip_enabled — a faixa embaixo dos pés (hero_status_strip.gd), o
    layout que está no ar;
  • status_pip_at_core — a caixa no vão da dock (core_status_pip.gd),
    testada e reprovada, guardada atrás da chave.
```

<a id="bloco-6"></a>
## `bloco-6`

```
─────────── O QUE A PLAQUINHA MOSTRA (leitura, não desenho) ───────────
Três desenhos diferentes já pediram os MESMOS dois números — a linha acima
da cabeça (hero_status_pip.gd), a caixa no vão da dock (core_status_pip.gd)
e a faixa embaixo dos pés (hero_status_strip.gd). Cada um lendo por conta
própria é a receita conhecida: um esquece a reserva da ordem selada e passa a
mentir o ouro num layout só.
```

<a id="spendable-gold"></a>
## `spendable_gold`

```
O OURO que o dono da placa pode GASTAR agora: o cofre menos o que a ordem
selada vai levar na virada. O var real não é tocado (cancelar continua sem
reembolso) e o blefe continua escondido — quem decide quanto some é
GoldLedger.reserved_display, ver o cabeçalho dele.
```

<a id="charge-state"></a>
## `charge_state`

```
As CARGAS DE INTERROMPER e o andamento da recarga, em viradas INTEIRAS:
{charges, max, beats_done, beats_total}. `max` 0 quando o sistema está
desligado — aí não há o que desenhar. `cooldown_left` conta pra baixo, então
o que já passou é o total menos ele.
```
