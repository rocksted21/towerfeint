# Notas de `scripts/heroes/hero_ultimate_beat_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
hero_ultimate_beat_tuning.gd — O COMPASSO DO ULTIMATE: em que segundo da
música de cada herói entra a BATIDA FORTE, e de quanto em quanto tempo vem
a próxima. Resource editável pelo Inspector (regra da casa: número de tuning
vira .tres, não const espalhado). Instância padrão em
res://tuning/hero_ultimate_beat_tuning.tres.

─────────────── POR QUE ISTO EXISTE (2026-09-07) ───────────────
Pedido do usuário: "cada música desses heróis tem uma pequena intro de cerca
de dois segundos, e então tem uma batida forte que começa a música (...) eu
não quero que o herói chegue de uma vez no campo de batalha batendo. Eu
quero que tenha uma pequena intro, e ali nesse tempo da música o herói vai
bater, vai fazer algum efeito forte."

Então a CHEGADA do herói (a queda, o baque, o anel de choque — o `on_entry`
da receita) deixou de durar um tempo fixo e passou a durar exatamente até a
batida: o congelamento dramático segura a cena pela intro inteira e o herói
pousa NO tempo. Depois disso, cada golpe cai numa batida seguinte.

─────────────── COMO ACHAR O NÚMERO DE UM HERÓI ───────────────
O nome do arquivo de música já traz a resposta do usuário
("ultiamte-02-12-tempo.mp3" = batida em 2,12s). Pra conferir/afinar sem
abrir DAW, dá pra medir a energia do mp3 (no Mac, `afconvert -f WAVE -d
LEI16 x.mp3 x.wav` e olhar os picos): foi assim que saíram os números do
Gorlas abaixo — a intro dele bate em 0,758 / 1,447 / 2,135, ou seja um
pulso a cada ~0,689s (87 BPM), e o corpo da música entra no pulso seguinte,
~2,82s.

─────────────── DESLIGADO = COMPORTAMENTO ANTIGO ───────────────
`downbeat = 0` significa "este herói ainda não foi acertado com a música":
ele usa o congelamento fixo (HeroUltimateSystem.FREEZE_SECONDS) e a cadência
da própria receita (LEAD_IN/TICK_INTERVAL), exatamente como antes. É de
propósito — o usuário pediu pra fazer UM HERÓI POR VEZ, começando pelo
Gorlas. Os números dos outros três estão anotados no comentário de cada um,
esperando a vez deles.
```

<a id="orc-downbeat"></a>
## `orc_downbeat`

```
───────────────────────── GORLAS (orc) ─────────────────────────
audio/Musicas/Herois/Orc_Gorlas/ultiamte-02-12-tempo.mp3
Segundo da música em que entra a batida forte — é NESTE instante que o
machado dele encosta no chão. 0 desliga a sincronia (volta ao fixo).
```

<a id="vampire-downbeat"></a>
## `vampire_downbeat`

```
───────────────────────── VELARA (vampire) ─────────────────────────
audio/Musicas/Herois/Vampire/ultiamte-02-16-tempo .mp3. LIGADA EM 2026-09-07
("a música de ultimate tem a intro em 2:16, é praticamente igual ao
Gorlas"). A medida de energia bate: pico em 2,155s.

A faixa é de 129 BPM (nome do pacote de stems) = 0,465s por tempo. Ela
começou em DOIS tempos (0,930), pra não perder o caráter de dentada grande —
e voltou pra UM em 2026-09-07, quando o usuário pediu mais velocidade no
golpe: "aumentar o attack speed dela no ult". Um empurrão por tempo, seis
empurrões, seis caixões. A barricada sobe no talo da música.
```

<a id="infernal-downbeat"></a>
## `infernal_downbeat`

```
───────────────────────── ZARAK (infernal) ─────────────────────────
audio/Musicas/Herois/Infernal_Zarak/ultimate_02_20_tempo_batida.mp3. LIGADO
em 2026-09-07 ("a música dele tem intro de 02:20").

A medida de energia põe o pico em 2,255 e a grade da intro em 0,07 / 0,41 /
1,16 / 1,53 / 2,25 — um tempo a cada ~0,366s (164 BPM). Fiquei com o 2,20
que ele disse (é a música dele, e o nome do arquivo concorda); se o pouso
sair um tiquinho antes do baque, 2,25 é o outro candidato, e é só mexer
aqui.

Como no caso da Velara, o golpe cai a cada DOIS tempos: 0,733s — que por
acaso é quase o TICK_INTERVAL que ele já tinha (0,74). Ele entrou no
compasso praticamente sem mudar de ritmo.
```

<a id="slime-downbeat"></a>
## `slime_downbeat`

```
───────────────────────── LUMALI (slime) ─────────────────────────
audio/Musicas/Herois/Slime/ultimate_04_05.mp3. LIGADO em 2026-09-07, e ele é
o DIFERENTE dos quatro — foi o próprio usuário quem desenhou a solução:
"podemos manter os 2 segundos de card, cortar pro jogo, e nesses 2 segundos
que sobram da intro pensarmos em algo".

MEDIDA vs. NOME DO ARQUIVO: o nome diz 04_05 mas a batida forte está em
4,21 — entre 4,0 e 4,2 a faixa está em SILÊNCIO (3% de energia) e o estouro
entra em 4,21 com 95%. 170ms é diferença que se ouve, então fiquei com a
medida; se soar adiantado, 4,05 é o outro candidato.

A grade da intro dela bate de 0,525 em 0,525 (0,03 / 0,54 / 1,58 / 2,63 /
4,21), e 4,21 - 4 x 0,525 = 2,11: por isso o cartão dura 2,11s. Ele fecha
num tempo da música, e sobram exatamente QUATRO tempos de ela andando pelo
campo plantando bomba antes do estouro (ver slime_ultimate.gd).
```

<a id="orc-card-seconds"></a>
## `orc_card_seconds`

```
─────────────── QUANDO O CARTÃO SAI (e o herói pousa) ───────────────
0 = no fim da abertura, junto com a batida forte — é o caso dos três
primeiros: a intro deles tem ~2s, o cartão preenche ela inteira e o herói
pousa no baque.

A intro da Lumali tem QUATRO segundos. O mundo fica parado a abertura toda
(é a cena dela), mas quatro segundos de cartão seriam cartaz demais: ele sai
em 2,11s, ela POUSA aí e passa os dois segundos seguintes andando pelo campo
e arremessando gosma — a única peça em movimento num mundo congelado, que é
um jeito que este jogo já usa (relíquia, INTERROMPER). No downbeat as gosmas
estouram e o mundo destrava junto.
```
