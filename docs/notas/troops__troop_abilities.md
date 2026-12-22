# Notas de `scripts/troops/troop_abilities.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_abilities.gd — bloco de HABILIDADES ESPECIAIS tirado de
troop_system.gd no split de 2026-08-22 (o arquivo tinha passado de 1900
linhas, e as unidades especiais — Lich com 3 skills, Cobra do Vampiro,
splash do Gnoll de Pedra — já respondiam por boa parte do texto). Aqui
mora todo ataque que NÃO é o golpe/tiro genérico de troop_combat.gd: cast
e as skills do Lich (Tornado de Fogo/Pilares de Fogo hoje no rodízio —
era Míssil Arcano/Nova de Gelo, gelo -> fogo 2026-08-27; o Grimório
também existe aqui mas saiu do rodízio no mesmo dia, "skill antiga"), o
disparo normal do Beholder, o boomerang da Cobra, e o slam em área do
Gnoll.

`ts` é a referência de volta pro TroopSystem (a fachada que junta os 4
módulos, ver troop_system.gd) — usado sempre que este arquivo precisa
chamar algo que mora em combate/movimento/visual (ex.: _damage_group,
_split_single_member, _troop_world_position). Chamadas a funções deste
PRÓPRIO arquivo continuam diretas, sem `ts.`.

Só pras consts de timing da onda (WAVE_MAX_DISTANCE/STEP_COUNT/
STEP_STAGGER, ver _wave_hop_delay) — não instancia a cena, só lê os
números pra não duplicá-los aqui também.
```

<a id="stone-gnoll-boulder-scene"></a>
## `STONE_GNOLL_BOULDER_SCENE`

```
Pedregulho arremessado pelo Gnoll de Pedra (ver "boulder_throw" em
troop_registry.gd/_resolve_boulder_throw_impact) — mesma arte estática de
Projectile_Pedregulho.tscn usada pelo arremesso, sem script próprio (o voo
em arco é feito de fora, ver _step_boulder_arc).
```

<a id="stone-gnoll-boulder-travel-time"></a>
## `STONE_GNOLL_BOULDER_TRAVEL_TIME`

```
Tempo de voo do pedregulho (mais lento que RANGED_PROJECTILE_TRAVEL_TIME —
ver arcane_feint_match.gd — porque o alcance desta skill é o dobro, 4
grids, e o arco por cima precisa de tempo pra se ler na tela) e altura do
arco em pixels (ver _step_boulder_arc). 0.42 -> 0.7 (2026-08-22, pedido do
usuário: "quero TODOS os projéteis mais lentos, não só um") — mesma
proporção de desaceleração de RANGED_PROJECTILE_TRAVEL_TIME, já que este
não usa aquela constante (tem arco próprio, não linha reta).
```

<a id="splash-falloff"></a>
## `SPLASH_FALLOFF`

```
Ataque em área do Gnoll de Pedra (Onda Gama e pedregulho): o alvo central
— o inimigo mais perto do ponto de impacto — leva o dano cheio; todo grupo
pego só pelo respingo ao redor leva METADE (pedido do usuário 2026-08-31,
"achando muito forte"). A Torre_Orc_Alcance, que usa a mesma pedra, NÃO
tem mais respingo nenhum (ver _apply_orc_boulder_hit em orc_tower.gd).
```

<a id="double-wave-splash-falloff"></a>
## `DOUBLE_WAVE_SPLASH_FALLOFF`

```
Nerf 2026-08-31 (pedido do usuário: nível 3 "engolindo o exército" — a
Onda Dupla desliga a trava de lane, ver `double_wave` em
_resolve_splash_impact, então o respingo passa a alcançar TODAS as lanes
dentro do raio, não só a linha da tropa). O alvo central continua no dano
cheio; quem só pega o respingo da onda dupla leva uma fatia MENOR que o
SPLASH_FALLOFF normal (0.5 -> 0.3), já que agora tem muito mais gente
dentro da área. Não é dano duplicado (cada inimigo só entra uma vez no
loop, mesmo cabendo nas duas lanes do leque) — é só a área maior batendo
mais fraco fora do alvo central.
```

<a id="boulder-level3-damage-mult"></a>
## `BOULDER_LEVEL3_DAMAGE_MULT`

```
Nerf 2026-08-31 (pedido do usuário: "o pedregulho do nível 3 tá foríssimo,
desce pela metade esse dano"): o arremesso de pedregulho (2ª skill do Gnoll
de Pedra, ver _apply_boulder_splash_damage) usa o mesmo _troop_damage_roll
de qualquer golpe — o ataque já escala com o nível via TROOP_LEVEL_STATS
(attack_bonus: +0/+3/+6), então nível 3 (ataque 9) já bate mais forte que
nível 2 (ataque 6) por si só. O corte de 0.5 inicial derrubava o nível 3
(9×0.5=4.5) pra ABAIXO do nível 2 (6) — o usuário confirmou que quer o
nível 3 igualado ao 2, não mais fraco: 9×(2.0/3.0)=6.
```

<a id="ricochet"></a>
## `ricochet`

```
Quique do Slime à Distância e Ninhada do Slime Chefe (2026-09-05, faxina de
identidade do Lumali — ver os cabeçalhos de slime_ricochet.gd e
slime_boss_spit.gd). Módulos próprios pelo mesmo motivo do reanimate acima:
comportamento de UMA tropa não engorda este arquivo.
```

<a id="slime-projectile-script"></a>
## `SLIME_PROJECTILE_SCRIPT`

```
Script comum aos projéteis de TROPA do Slime (Alcance/Chefe, ver
projectile_slime.gd) — usado só pra identificar "isso é um projétil do
Slime" em _launch_beholder_projectile sem precisar do tipo/herói ali.
Ver o z_index especial deles (2026-08-30, pedido do usuário).
```

<a id="target-spears"></a>
## `_target_spears`

```
Lanças cravadas em campo agora (ver ProjectileSpear.embed_in_target/
play_impact e _claim_spear_slot logo abaixo) — cada entrada é
{"target": Dictionary, "spear": Node2D}. NÃO é estado de jogo (nunca
entra no snapshot de rede, nunca é lido por combate/dano): é só o
controle de "quantas lanças cravadas este alvo pode acumular ao mesmo
tempo", pedido do usuário 2026-09-04 ("várias lanças na mesma tropa não
ficou bom, tem que ser só 1"). Cada lado da rede (host e cliente) monta a
sua PRÓPRIA lista sozinho, olhando só os projéteis que ELE instanciou
localmente (ver net_match.record_projectile) — não precisa sincronizar
nada, o resultado visual já bate dos dois lados.
```

<a id="resolve-pending-casts"></a>
## `_resolve_pending_casts`

```
Fecha o "casting" do Lich (ver "cast_duration" em troop_registry.gd) —
quem chegou no fim da conjuração dispara de verdade. A skill
(Míssil Arcano / Grimório) já foi decidida no INÍCIO do cast (ver
"lich_pending_skill" em ts._troops_fight — o Grimório precisa saber cedo
pra mostrar pentagrama/mesa durante o próprio cast). Simplificado
2026-08-22 (voltou a ser 1 ataque só — 3 réplicas de swing bugavam: se o
alvo da 1ª morresse, o Lich já ficava livre pra andar enquanto as
réplicas seguintes ainda estavam agendadas, tocando fora de sincronia);
os "3 projéteis" agora saem todos deste MESMO golpe (ver
_fire_lich_missile), só escalonados entre si.
```

<a id="troop-behavior"></a>
## `_troop_behavior`

```
Instância do script de comportamento desta tropa (ver
scripts/game.troops/troop_behavior.gd), cacheada por tipo — null pra tropa
sem script próprio (a maioria hoje), que cai nos fallbacks genéricos de
sempre em quem chama.
```

<a id="split-dying-troop"></a>
## `_split_dying_troop`

```
--- Exército Slime (2026-08-26) --------------------------------------
As três habilidades que não são golpe genérico: Divisão (linha de
frente), poça da cusparada (alcance) e a boca do Chefe. O ácido da elite
não está aqui de propósito — virou status genérico em troop_combat.gd
(ver ACID_STATUS), do mesmo naipe do fogo do Demônio, pra qualquer torre
ou tropa futura poder corroer sem saber o que é um slime.
```
