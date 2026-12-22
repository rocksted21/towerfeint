# Notas de `scripts/troops/projectile_spear.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
projectile_spear.gd — só o TEATRO da lança do Caçador Orc no ar (pedido do
usuário 2026-08-31 original: "dar vida ao movimento"; refeito 2026-09-03
depois da queixa "às vezes bate com o cabo em vez da ponta, parece
fraco"); 2026-09-04, 2ª correção depois da queixa "a spear tá sendo
atacada de lado... é pra ser reto": a versão de 2026-09-03 escrevia
`_art.rotation` só com o chacoalho, ZERADO no centro — isso APAGAVA a
rotação que cada cena vinha com no editor (Spear_Nivel1 = -90°,
Spear_Nivel2/3 = 0°) e cravava a ponta sempre em pé (a arte é desenhada
com a ponta pra CIMA), perpendicular ao trajeto em vez de alinhada a ele.
Ver ProjectileSpearTuning.art_forward_offset_rad, agora o CENTRO de toda
escrita de `_art.rotation` neste arquivo. NÃO mexe em dano, alcance nem
trajeto: quem move a lança continua sendo o tween de TroopAbilities.
_launch_beholder_projectile (com o arco curto vindo de metadata/
travel_arc_height na cena). Aqui só:
  * mantém a ARTE com a PONTA sempre virada pra frente (offset fixo +
    rotação do nó raiz, que já é travado na direção do voo, ver
    "projectile.rotation" no chamador — antes a arte cambaleava livre e
    podia terminar o voo em qualquer ângulo, inclusive de cabo pra
    frente); um chacoalho pequeno em cima disso só pra não ficar rígida
    demais;
  * na chegada (play_impact, mesmo convênio de tower_system): estica a
    arte um instante (golpe entrando com força), crava e vibra no lugar
    (em vez de simplesmente sumir), corta o rastro, solta a poeirinha do
    nó "Core", e só ENTÃO desbota em vez do queue_free() seco.
Tuning (chacoalho/esticada/cravada/tempo preso) em ProjectileSpearTuning —
ver res://tuning/projectile_spear_tuning.tres, regra do projeto: valor de
ajuste vira .tres editável no Inspector, não const espalhada pelo script.

CRAVADA NO ALVO (2026-09-04, pedido do usuário: "fazer a spear se prender
no inimigo como se tivesse cravado nele... presa tipo uns 2 segundos e
some"): embed_in_target guarda a Dictionary do alvo (POR REFERÊNCIA, mesmo
truque do rojão serpenteante em TroopAbilities/_launch_beholder_
projectile) + a fachada TroopSystem; play_impact() calcula o deslocamento
entre onde a PONTA da lança encostou e a origem global do primeiro corpo
visual do alvo NAQUELE instante; daí em diante _process (que continua
rodando, não desliga mais) reaplica esse deslocamento em cima da origem
ATUAL desse corpo todo frame — a lança "gruda" no corpo em vez de ficar
catando poeira num ponto morto do chão enquanto o inimigo marcha. Se não
houver corpo visual, usa a posição lógica do pelotão como fallback. Sem alvo vivo pra seguir (morreu
no mesmo golpe, ou saiu de campo depois) ela só para de tentar e fica
parada onde cravou — nunca dá erro.

ÂNCORA PELA PONTA (2026-09-04, o usuário desenhou um nó Area2D "ponta" na
cena marcando onde fica a ponta de verdade, ver Projectile_spear1.tscn):
sem esse nó, a âncora cai de volta pro pivô do nó raiz (o comportamento de
antes). Com ele, é a PONTA — não o pivô do nó raiz — que fica exatamente
em cima do alvo. 2ª correção (a 1ª só preservava a folga que o pivô já
tinha em relação ao alvo, o que na prática não mudava quase nada — a
ponta continuava saindo pra fora do corpo pequeno da tropa, ver print do
usuário): agora a ponta é TRAVADA exatamente na posição do alvo, sem
folga nenhuma — _tip_offset_from_root (vetor global medido no impacto) é
subtraído da origem global do primeiro corpo visual do alvo pra saber onde
o nó RAIZ tem que ficar. A escrita também usa global_position, mantendo as
coordenadas no mesmo espaço mesmo se o pai do projétil tiver transformação.

PONTA VISUAL PRESA AO MARCADOR (2026-09-15): _ready captura o ponto
equivalente ao Area2D dentro da arte; _pin_art_tip_to_marker reposiciona o
AnimatedSprite2D para girar e esticar ao redor dessa ponta. Assim a arte não
escapa do alvo durante o chacoalho do impacto.

SÓ 1 LANÇA CRAVADA POR ALVO (2026-09-04, pedido do usuário: "várias
lanças na mesma tropa não ficou bom, tem que ser só 1"): play_impact()
registra a cravada em TroopAbilities._claim_spear_slot, que aposenta
(retire_now(), fade rápido) a(s) lança(s) mais antiga(s) já cravada(s)
no MESMO alvo antes de aceitar esta.
```

<a id="tip-offset-from-root"></a>
## `_tip_offset_from_root`

```
Vetor MUNDIAL fixo de root -> ponta, capturado no impacto — fixo
porque a rotação do nó raiz não muda mais depois do impacto. Zero quando
não há nó "ponta" na cena (degenera pro pivô do raiz, comportamento de
antes de 2026-09-04).
```

<a id="embed-in-target"></a>
## `embed_in_target`

```
Chamado por TroopAbilities._launch_beholder_projectile logo depois de
instanciar a cena (opt-in por método — só a lança tem isto hoje). Só
guarda a referência; o cálculo do deslocamento acontece em play_impact(),
que é quando a lança de fato para de voar.
```

<a id="bloco-4"></a>
## `bloco-4`

```
Ponta sempre pra frente (art_forward_offset_rad de base — a arte é
desenhada com a ponta pra CIMA, não alinhada ao voo, ver comentário em
ProjectileSpearTuning — relativa ao nó raiz, que já está travado na
direção do voo) + um chacoalho pequeno pra dar vida sem nunca virar
cambalhota — é o oposto do giro livre de antes, que podia terminar o
voo em qualquer ângulo (inclusive de cabo pra frente).
```

<a id="follow-embed-target"></a>
## `_follow_embed_target`

```
Reaplica, TODO frame, a origem global ATUAL do primeiro corpo visual do
alvo — é isto que faz a lança "andar junto" do corpo em vez de ficar
cravada num ponto fixo do chão enquanto ele marcha. Sem corpo visual,
usa a posição lógica do pelotão. A PONTA (não o pivô do nó raiz) é
TRAVADA bem em cima da origem do corpo, sem folga nenhuma — por isso move
global_position do nó RAIZ para "origem do alvo MENOS o vetor
root->ponta" (_tip_offset_from_root): isso faz a ponta cair exatamente
no ponto (0, 0) do corpo. Corrigido 2026-09-04 depois do print mostrando a ponta
saindo pra fora do corpo pequeno da tropa: a 1ª versão só preservava a
folga que a ponta JÁ tinha em relação ao alvo no instante do impacto
(quase zero, então não resolvia nada de verdade).
```

<a id="embedded-z-index"></a>
## `EMBEDDED_Z_INDEX`

```
Chegada — TroopAbilities._launch_beholder_projectile chama isto no lugar
do sumico padrão quando a cena tem o método.
z_index acima de game.troop_body_layer (2, ver arcane_feint_match.gd) —
em VOO a lança fica em 1 (TroopAbilities._launch_beholder_projectile,
"abaixo das tropas e em cima do chão", mesmo padrão de todo projétil de
tropa), mas cravada ela precisa desenhar POR CIMA do corpo em que
grudou, senão passa os "stuck_duration" inteiros por trás do inimigo —
exatamente o que lia como "a lança fica no chão" (queixa do usuário
2026-09-04): 2s escondida atrás do corpo, no lugar de presa nele.
```

<a id="bloco-7"></a>
## `bloco-7`

```
Vetor root->ponta AGORA — fixo dali pra frente, porque a rotação do
nó raiz não muda mais depois do impacto. _follow_embed_target usa
isto pra travar a PONTA (não o pivô do raiz) exatamente em cima do
alvo, sem nenhuma folga.
```

<a id="bloco-8"></a>
## `bloco-8`

```
Trava a ponta no alvo JÁ NESTE FRAME (não espera o próximo
_process) — sem isto o 1º instante do gesto de impacto (esticada/
cravada) ainda desenhava a partir do ponto onde o TWEEN de voo
largou a lança, não de onde a ponta precisa ficar.
```

<a id="bloco-9"></a>
## `bloco-9`

```
Cravada: a lança "finca" e vibra no lugar por um instante — decaindo
até parar — em vez de já sair desbotando. tween_method chama
_apply_embed_shake em cada passo com t indo de 1.0 (vibração cheia) a
0.0 (parada), rodando em paralelo com a esticada acima.
```

<a id="bloco-10"></a>
## `bloco-10`

```
Fica ali PRESA (seguindo o alvo, ver _follow_embed_target acima) pelo
tempo cheio antes de começar a desbotar — pedido do usuário: "presa
tipo uns 2 segundos e some", não os ~0.3s de antes (só o gesto do
impacto, sem tempo nenhum de ficar visivelmente cravada).
```

<a id="retire-now"></a>
## `retire_now`

```
Chamado por TroopAbilities._claim_spear_slot quando uma lança NOVA crava
no MESMO alvo que esta já ocupava — pedido do usuário 2026-09-04: "1 lança
por tropa... o resto pode ir pro chão ou simplesmente sumir a spear
anterior". Corta o tween de impacto em andamento (senão ele brigaria com
o fade daqui pelo mesmo "modulate:a") e desbota rápido, sem esperar o
stuck_duration inteiro.
```

<a id="flight-z-index"></a>
## `flight_z_index`

```
2026-09-14, queixa do usuário: "não tá disparando a spear!! às vezes vejo ela
no chão mas não tô vendo ela sendo disparada, o trajeto dela não existe".
Não era o disparo: era ORDEM DE DESENHO. Os corpos das tropas moram na camada
Y-ordenada game.troop_body_layer, que é z_index 2 (ver match_bootstrap.gd), e
todo projétil de tropa nascia em z_index 1 — ou seja, a lança voava ATRÁS de
todo mundo, no meio exato da briga onde há mais corpo pra tapar. Só reaparecia
no impacto, porque play_impact() sobe pra EMBEDDED_Z_INDEX (3) — daí "às vezes
vejo ela no chão", que era a lança já cravada.

flight_z_index é o z do VOO, lido por TroopBeholder._projectile_flight_z_index
(e pelo cliente, em net_vfx_replay.gd). Fica no mesmo 3 da cravada: a lança
não "pula" de camada na chegada, é visível do começo ao fim. Quem não tem a
propriedade continua no que já tinha (1, ou 0 pros projéteis do Slime).

Na mesma leva: o nó "Trail" (a poeirinha que DESENHA o trajeto no ar) estava
com visible = false em Projectile_spear1.tscn — só nessa, as versões 2 e 3
sempre tiveram o rastro ligado. E a cena de nível 1 é a única que o Caçador
Orc usa hoje (TroopProjectiles.LAZY_PATHS aponta orc_hunter pra ela nos 3
níveis), então o rastro nunca aparecia em partida nenhuma.
```
