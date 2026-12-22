# Notas de `scripts/troops/slime_ricochet.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
slime_ricochet.gd — o QUIQUE do Slime à Distância (slot alcance do Lumali),
módulo próprio pendurado em TroopAbilities (ver troop_abilities.gd/_init e
o encaminhamento ts._slime_ricochet_from), no mesmo naipe do
skeleton_reanimate.gd do Infernal.

Substitui a Cusparada (a poça de goo em área que a tropa soltava até
2026-09-05) — o porquê da troca está inteiro em slime_ricochet_tuning.gd,
junto dos números. Em uma frase: grudar virou trabalho exclusivo das TORRES
do Slime, e cada tropa ficou com um verbo próprio.

COMO FUNCIONA: o alvo mirado leva o golpe cheio pelo caminho de sempre (ver
TroopRangedFire._resolve_ranged_impact). Daí em diante, a bola SALTA: do
corpo que acabou de ser acertado pro inimigo vivo mais próximo DELE (não do
atirador) dentro de `bounce_radius`, tirando `damage_falloff` do golpe a
cada salto, até acabarem os saltos do nível ou não sobrar ninguém no raio.
Ninguém é acertado duas vezes na mesma cadeia.

O projétil de cada salto é a MESMA cena do tiro que saiu (gelo/elétrico/
mordida, por nível — ver TroopRangedFire._slime_ranged_projectile_override):
é a leitura de "a mesma bola continuou quicando", não um efeito novo. Só o
tempo de voo muda (ver bounce_travel_time).

`game` é a partida (Node2D); `ts` é a fachada TroopSystem. As Dictionary de
tropa andam por REFERÊNCIA em toda a cadeia, nunca por índice: a lista
game.troops é reconstruída inteira sempre que alguém morre (ver
_set_troops), e um índice guardado entre um salto e o outro apontaria pro
corpo errado.
```

<a id="start-chain"></a>
## `start_chain`

```
Começa a cadeia. Chamado de TroopRangedFire._resolve_ranged_impact, no
frame em que o tiro encosta — depois do dano cheio no alvo mirado, no lugar
exato em que a poça de gosma era aplicada antes.

`damage` é o golpe CHEIO que o alvo mirado levou; o primeiro salto já sai
reduzido por damage_falloff. `projectile_scene` é a cena do tiro que acabou
de chegar, pra o salto continuar com o mesmo corpo na tela (null cai na cena
padrão do tipo, ver abaixo).
```

<a id="scene"></a>
## `scene`

```
Nível 1 não tem cena por nível (ver TroopRangedFire.
_slime_ranged_projectile_override, que devolve null nele) — cai na cena
padrão do tipo, a mesma que o tiro que acabou de chegar usou. Sem isto o
salto tentaria instanciar null.
```

<a id="nearest-unhit-enemy"></a>
## `_nearest_unhit_enemy`

```
O inimigo vivo mais próximo de `center`, dentro de bounce_radius, que ainda
não foi acertado nesta cadeia. Compara por is_same() e não por índice pelo
motivo do cabeçalho (a lista se reconstrói a cada morte). Devolve {} quando
a cadeia acabou.
```
