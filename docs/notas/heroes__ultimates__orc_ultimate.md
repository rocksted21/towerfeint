# Notas de `scripts/heroes/ultimates/orc_ultimate.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
orc_ultimate.gd — "GIRO DE GUERRA". Uma das 4 receitas de ultimate de herói
(registro em scripts/data/hero_ultimates.gd, motor em
scripts/heroes/hero_ultimate_system.gd, que documenta o contrato de
constantes/métodos que este arquivo cumpre).

Pedido do usuário 2026-08-31: "o orc por exemplo ele vai ali no meio e desce
a porrada em vários enemys tropas, batendo e dando girada com o cacetete".
A ASSINATURA dele, o que faz o golpe ser reconhecível como sendo DO ORC e
de mais ninguém (a queixa da 1ª versão era exatamente essa — "infernal,
mesma coisa que o orc; slime, mesma coisa que o orc"):
 - é FÍSICO e vem do CHÃO: o terreno é arrancado numa crista que varre a
   lane pra frente (Onda Gama, ver gamma_wave_effect.gd — a mesma que o
   Gnoll de Pedra usa, referência do Hulk que o usuário escolheu em
   2026-08-21);
 - EMPURRA: cada golpe joga o pelotão pra trás (knockback), é o único dos 4
   que devolve terreno com o corpo;
 - é o que mais ANDA (ADVANCE_CELLS 4, o teto pedido) e o que mais INCHA
   (HERO_SCALE 1.34) — ele atravessa a lane empurrando a linha de frente.

Nenhuma arte nova: Onda Gama + anel de choque do soco + as lascas do
impacto da arma do Orc + o X de corte, tudo já no projeto.
```

<a id="entry-drop"></a>
## `ENTRY_DROP`

```
A queda mais alta dos quatro (~2,4 células): a chegada do Orc É o baque (ver
on_entry). Ele fica pendurado no ar durante a pausa e despenca no frame em
que o mundo destrava (ver ENTRY_MOVE_SECONDS/_entry_progress no motor).
Alto o bastante pra ler como salto, baixo o bastante pra ele continuar
dentro do enquadramento da câmera enquanto espera — sumir de tela por um
segundo leria como bug, não como suspense.
```

<a id="wave-fan-degrees"></a>
## `WAVE_FAN_DEGREES`

```
LEQUE de 3 cristas por cacetada — uma reta e uma pra cada lado, exatamente
o que a Onda Dupla do Gnoll de Pedra nível 3 faz (ver "double_wave_level" em
troop_registry.gd e _resolve_splash_impact em troop_abilities.gd). Pedido do
usuário 2026-08-31: "use o efeito do game wave que é mais legal
visualmente... daí deve fazer igual o especial nível 3 que também solta 3
game wave junto". A abertura é a mesma de lá, 40°.
```

<a id="hit-size"></a>
## `HIT_SIZE`

```
Tamanho dos estouros EM CIMA da vítima. Não é o 3x das poças/caixões (esses
cobrem chão; estes ficam colados num corpo, e a 3x viram uma mancha que
esconde quem está apanhando) — mas o dobro, sim: a 1x eles sumiam no meio do
estrago da onda.
```

<a id="bloco-5"></a>
## `bloco-5`

```
Pulo pro alto no instante em que a CRISTA chega naquele corpo (não no
frame do golpe): sem o atraso, quem está longe pula antes da placa de
terra passar por ele e entrega que o dano foi instantâneo. O sentido
do empurrão segue a crista (`dir` — ver _spawn_wave_fan).
```

<a id="on-finish"></a>
## `on_finish`

```
O FECHO: ele VIRA e descarrega pra trás. Ideia do usuário 2026-09-01 — o
golpe final era só imagem (a lane à frente já estava limpa, e as cristas
saíam voando longe sem tirar nada de ninguém): "pode remover esse último
golpe dele, a não ser que ele vira de costas e faça o último golpe pra
trás".

Virar pra trás é melhor que remover porque dá ao fecho o único alvo que
ainda importa: quem PASSOU por ele e está preso entre o herói e o núcleo
azul (ver HeroUltimateSystem._hold_the_line/targets_behind). O golpe que
fecha a cena vira, então, a última linha de defesa — que é o que este
ultimate inteiro é.
```

<a id="spawn-wave-fan"></a>
## `_spawn_wave_fan`

```
O LEQUE de cristas de terra: uma reta pro lado inimigo (+x, o azul avança
pra direita) e uma pra cada lado, abertas em WAVE_FAN_DEGREES. É a Onda
Dupla do Gnoll de Pedra nível 3 copiada tal e qual (ver o comentário em
WAVE_FAN_DEGREES) — o que ali é a recompensa do último upgrade, aqui é o
golpe de uma vez na partida inteira, então sai em TODA cacetada.
`forward` é +1 pro lado inimigo (o normal) e -1 pro lado do próprio núcleo
(só o fecho, ver on_finish) — em unidades HERO-RELATIVAS. `state.dir`
converte pra direção de MUNDO (+1 = x crescente/azul, -1 = x decrescente/
vermelho, ver HeroUltimateSystem._forward_dir): multiplicar os dois dá o
sentido real, nos dois eixos possíveis (azul mira +x, vermelho mira -x, e
o fecho de qualquer um dos dois vira pro lado oposto ao seu normal).
```

<a id="spawn-wave"></a>
## `_spawn_wave`

```
Uma crista. `direction` entra ANTES do add_child (o _ready da onda é quem lê
e já dispara a cascata) — mesma convenção de
troop_abilities._spawn_gamma_wave_effect. spawn_ex() faz exatamente essa
ordem (propriedade antes do add_child) e de quebra registra o efeito pro
cliente ver a onda também (ver hero_ultimate_fx.gd).
```
