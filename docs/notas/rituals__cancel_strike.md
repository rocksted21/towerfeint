# Notas de `scripts/rituals/cancel_strike.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
cancel_strike.gd — O GOLPE ATRAVESSANDO O VÃO: o projétil de tribo que sai
do herói que interrompeu e pousa na barra de cast inimiga no frame exato em
que ela quebra, mais o estouro na chegada.

─────────────────────────── O PEDIDO ───────────────────────────
2026-09-05, depois da repaginada da cena (ver cancel_scene.gd): "só a
animação de ataque do herói está meio sem graça — o que acha dele soltar um
projétil característico da tribo dele?".

─────────────────── O QUE ESTAVA FALTANDO DE VERDADE ───────────────────
Não era enfeite: era CAUSA. O herói golpeava de um lado e a barra tremia do
outro — dois eventos simultâneos, sem nada ligando um ao outro. Os 0,4s de
preparação (game.CANCEL_WINDUP_SECONDS) eram tempo morto na imagem; quem
sustentava aquele intervalo era só o som (zumbido subindo, silêncio antes do
estalo). Com algo cruzando o vão, a preparação vira contagem regressiva
VISÍVEL, e a quebra deixa de ser "a barra explodiu" pra ser "ele quebrou".

Duas decisões de leitura que valem estar escritas:

1. MIRA NA BARRA, NÃO NO HERÓI INIMIGO. O que morre é o ritual — o herói
   adversário não perde nada (nem vida, nem posição). Um projétil acertando
   ELE diria "dano no herói", que é mentira sobre a regra.
2. O GOLPE DELE ACERTA NO LANÇAMENTO. Antes a pose de ataque só chegava ao
   quadro de impacto no instante da quebra (ver MatchRenderer.
   _hero_attack_impact_frame) — se o projétil saísse dali, não sobrava
   viagem. Agora o braço fecha em TUNING.strike_launch_t da preparação, e a
   coisa voa o resto do caminho. É o mesmo golpe, com o tempo redistribuído.

─── POR QUE DESENHADO, E NÃO UMA CENA DE PROJÉTIL DE VERDADE ───
Mesma razão dos clones da investida (ver interrupt_dash.gd): tudo isto
acontece com Engine.time_scale = 0. Projétil de verdade neste jogo é nó com
tween/processo (ver scripts/troops/projectile_spear.gd) — instanciado aqui
ele nasceria parado no ar e só andaria depois que a pausa acabasse, ou seja,
depois da barra já ter quebrado. Aqui a posição sai do relógio de parede.

─── ONLINE DE GRAÇA ───
Tudo é derivado da marca de cancelamento (game.cancel_marks), que já viaja
inteira no retrato: `payer_cell` (de onde sai), `target` (onde pousa) e
`started_ms` (o relógio, já convertido pro tempo local em
net_match._client_cancel_marks). Nenhum campo novo de protocolo.
```

<a id="shape-by-hero"></a>
## `SHAPE_BY_HERO`

```
A forma de cada tribo. As identidades saem do que cada herói JÁ É no jogo
(ver HeroUltimates.LOADOUT): o Orc gira o machado, o Infernal chove fogo, a
Vampira sangra a lane, o Slime arremessa ácido. Herói sem entrada aqui cai
no raio arcano genérico — nada quebra quando entrar herói novo.
```

<a id="bloco-3"></a>
## `bloco-3`

```
GRUDADO NA BARRA. Sem rastro (as cópias atrás congelariam junto e
denunciariam que nada está se movendo) e um tico maior, como quem
afunda no que acertou. É o único frame da cena em que o projétil fica
legível parado — aproveita e mostra a forma da tribo inteira.
```

<a id="launch-ratio"></a>
## `launch_ratio`

```
Fração da preparação em que o braço do herói fecha e o projétil sai. Lido
também por MatchRenderer._draw_hero, pra o quadro de impacto do sprite cair
nesse mesmo instante — se os dois desandarem, ele "joga" com o braço ainda
indo pra trás.
```

<a id="bloco-5"></a>
## `bloco-5`

```
─────────────────────────── O HIT STOP ───────────────────────────
Ver TUNING.strike_hitstop_seconds pro pedido e o porquê. Estas duas funções
são o efeito INTEIRO: `contact_age` diz quando o projétil encosta, e
`stalled_age` é um relógio que PARA nesse instante e só volta a andar depois
da quebra. Quem quiser congelar junto com o soco lê o tempo por ela em vez
do `age` cru — hoje o tremor/piscada da barra (CancelScene.windup_progress e
_draw_windup), a pose do herói (pose_frame) e o próprio voo (flight_t).
```

<a id="stalled-age"></a>
## `stalled_age`

```
Relógio da preparação com o hit stop embutido: anda normal até o contato,
TRAVA no contato durante o hit stop, e depois do impacto volta a andar (o
`age` cru, sem descontar nada — o que vem depois do impacto conta a partir
dele e não pode ganhar um deslocamento de brinde).
```

<a id="bar-point"></a>
## `_bar_point`

```
O MEIO DA BARRA condenada — o alvo é o ritual, não a torre nem o herói.

BUG CORRIGIDO EM 2026-09-05 (print do usuário: "veja como o projétil erra o
alvo da barra de progresso"): isto devolvia BAR_CENTER_Y fixo e ignorava o
`block_below` da marca. Só que o bloco palavra+barra TROCA DE LADO da torre
conforme onde o herói está (ver CastRing.place_block / RitualSystem.
_ritual_block_below): quando ele desce, a barra vai de y=-31 pra y=+25, e o
projétil continuava mirando 56px acima dela — pousava no vazio em cima da
torre enquanto os cacos saíam lá embaixo.
`origin` (o centro do footprint, carimbado na marca) e não a célula-âncora:
numa torre de 2–3 células as duas não são o mesmo ponto, e é em `origin` que
a barra está desenhada. Reserva pra marcas velhas/host antigo, igual
CancelScene._entry_origin — repetido aqui pelo motivo de sempre (os dois
arquivos se chamam, chamada cruzada entre class_name é onde o carregador do
GDScript tropeça).
```

<a id="bar-center-y"></a>
## `BAR_CENTER_Y`

```
Meio da barra de cast, em coordenadas locais da célula. As duas alturas são
repetidas aqui em vez de lidas de CancelScene de propósito: os dois arquivos
se chamam (a cena desenha o golpe, o golpe mira na barra da cena), e
referência cruzada entre dois class_name é justamente o caso em que o
carregador do GDScript tropeça. Se a barra mudar de altura, muda nos dois —
são poucas linhas de distância.
```

<a id="pose-frame"></a>
## `pose_frame`

```
QUADRO DA POSE DO HERÓI que está interrompendo, em três tempos (ver
MatchRenderer._draw_hero, que só repassa o `age` da marca):

  preparação   quadro 1 -> quadro de CONTATO, ao longo do voo... não: ao
               longo da PREPARAÇÃO até o lançamento (TUNING.strike_launch_t)
  contato      o quadro anotado em ImpactFrames.HERO_ATTACK_IMPACT_FRAMES
               (ou 3/4 da folha, o padrão da casa) — é aqui que o projétil
               sai da mão dele
  recuperação  os quadros que SOBRAM da folha, em strike_recover_seconds,
               e daí segura o último

Antes disto a pose congelava no contato e ficava lá os ~1,3s inteiros do
estilhaço. O braço parava no ar no meio do gesto — o "desforme" que o
usuário viu. Os quadros de recuperação existem em toda folha de ataque
(ninguém desenha um golpe que acaba no impacto) e nunca eram mostrados.
```
