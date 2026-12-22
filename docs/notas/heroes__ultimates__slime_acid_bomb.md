# Notas de `scripts/heroes/ultimates/slime_acid_bomb.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
slime_acid_bomb.gd — UMA bomba de ácido arremessada pelo Slime, peça da
ERUPÇÃO ÁCIDA (ver slime_ultimate.gd). Mesmo molde de infernal_meteor.gd:
o arremesso de verdade (arco no ar + luz de trajeto) mora aqui, a receita
só manda "joga uma bomba dali até ali" (ver SlimeUltimate._lob_bomb).

Pedido do usuário 2026-09-01: "o slime e o infernal luz no impacto e na
trajetória dos projéteis". Antes a bomba nascia JÁ no chão embaixo do
próprio herói (HeroUltimateFx.spawn direto) — sem viagem, não tinha
trajetória pra iluminar. Agora ela de fato voa do herói até o alvo,
carregando luz própria durante o arco (ver MatchLightingSystem.
attach_projectile_light, kind "elite" — mesmo preset do meteoro do
Infernal).

Corpo: a bola da Torre Slime Catapulta (mesmo projétil de sempre, só
pilotado à mão em vez de pelo voo genérico de torre — ver
tower_projectile_flight.gd). Sem arte nova: ela já sabe se apagar sozinha
(_fade_and_free, ver projectile_slime.gd), só não usamos o play_impact()
dela — o estouro de chegada é o BOMB_SCENE que a receita já usa em todo
outro lugar do golpe, pra a bomba lançada não destoar visualmente das que
nascem plantadas.
```

<a id="lob"></a>
## `lob`

```
`from`/`to` em pixel de mundo, `team` decide a cor da luz (P1/P2), `size`
é a escala do corpo em voo (mesma linguagem de HeroUltimateFx.spawn),
`burst_scene`/`burst_size` é o efeito que estoura ao pousar — a receita
quem escolhe, esta função só cuida do voo.
```

<a id="bloco-3"></a>
## `bloco-3`

```
Só o CORPO voando (puramente decorativo — ver o comentário grande em
NetMatch.record_ultimate_travel). Sem o arco senoidal real (mesma
simplificação de sempre, "a curva vira reta") — reta já lê como
arremesso pra uma viagem tão curta. Z_HIT é aproximado (o corpo de
verdade não seta z_index nenhum, fica no default da cena) — mesma
camada dos outros voadores deste golpe. O estouro do pouso (_land logo
abaixo) já viaja sozinho via HeroUltimateFx.spawn.
```
