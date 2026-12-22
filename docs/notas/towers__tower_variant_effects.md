# Notas de `scripts/towers/tower_variant_effects.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
tower_variant_effects.gd — as mecânicas NOVAS que a segunda leva de
variantes de torre trouxe (2026-09-02, ver TowerStats.TOWER_VARIANTS).

Por que um arquivo só pra isso: as variantes da primeira leva (MURALHA/
PÓLVORA, GUME/ESCOLTA, CERTEIRO/RAJADA, FORTALEZA/AVANÇO) só multiplicavam
número que já existia (vida, dano, cadência, alcance) — cabiam em uma
linha dentro de TowerVariants._apply_variant_mods. As quatro de agora
(SEMENTE, ENTULHO, SOMBRA, CARRASCO) precisam de comportamento
que o jogo não tinha: escada por nível, corpo que vira obstáculo, tropa
que a torre não enxerga e execução de alvo ferido. A quinta era o
ESTANDARTE (aura de torre), apagado em 2026-09-18 — ver
banner-bonus-historico logo abaixo. Cada uma
dessas mora aqui, `static`, e o site de leitura no combate/marcha continua
sendo UMA linha chamando este arquivo.

As outras duas da leva (MORTEIRO, CISÃO — a ATOLEIRO saiu em 2026-09-18) NÃO estão aqui de
propósito: elas reaproveitam habilidade que já existe no registry
("splash", "goo_*", "split_on_death") — cada uma virou só um fallback
`stats.get(k, troop.get(k))` no site que já lia aquela habilidade, o mesmo
padrão que o Diabrete/PÓLVORA usa em _explode_dying_troop.
```

<a id="semente-by-level"></a>
## `SEMENTE_BY_LEVEL`

```
SEMENTE (variante do melee_base): escada de investimento. Nível 1 é uma
tropa pior que a comum de propósito — quem escolhe SEMENTE está apostando
que vai conseguir evoluir a torre até 3 antes de precisar dela. Nível 3
paga a aposta com folga (2x vida, 1.6x dano), acima de qualquer outra
variante de melee_base num nível só.

O nível 4 só existe pro Altar/Forja central, nunca torre de jogador (mesma
observação de TowerStats.TOWER_LEVEL_STATS) — está aqui só pra tabela não
ter buraco.
```

<a id="apply-level-scaling"></a>
## `apply_level_scaling`

```
Escreve a escada da SEMENTE por cima dos mods da variante, com o nível da
torre que está cuspindo o reforço. Chamado de TowerSystem._spawn_tower_
reinforcements, no mesmo ponto onde a PÓLVORA resolve o dano de estouro
por nível.
```

<a id="banner-bonus-historico"></a>
## `banner_bonus` (HISTORICO)

```
HISTORICO — `banner_bonus` e `apply_banner` foram APAGADAS em 2026-09-18.

O que eram: ESTANDARTE (variante da torre ESPECIAL) — enquanto o corpo do
estandarte estivesse vivo em campo, TODO reforço que aquele mesmo DONO
cuspisse depois nascia 25% mais forte (hp_scale e attack_mult x1.25). Era
de time, não de torre, porque o corpo marcha e se afasta da torre que o
gerou; e não empilhava, senão a jogada ótima seria spammar torre especial.

Por que sumiu: a função procurava `variant == "estandarte"`, nome que saiu
do catálogo quando a variante virou PORTALANTE — e o PORTALANTE foi
apagado de vez em 2026-09-18 (ver docs/notas/data__tower_stats.md#bloco-28
-historico). Ou seja, já estava morta havia tempo: nunca devolvia bônus.

O custo de deixar morta era real, não só código feio: TowerReinforcements
._pulse chamava ela UMA VEZ POR TORRE a cada batida de reforço, e cada
chamada varria `game.troops` inteiro pra nunca achar nada — exatamente o
que a regra do projeto proíbe (nada de varrer tropa à toa; ver
"Checagem a cada 0.5s").

Se o buff de aura voltar algum dia, ele NÃO deve voltar assim: o dono do
bônus tem que ser carimbado na tropa no nascimento (como SOMBRA faz em
`stamp_spawn_effects`) ou mantido num contador por time atualizado por
evento — nunca uma varredura por torre por batida.
```

<a id="stamp-spawn-effects"></a>
## `stamp_spawn_effects`

```
SOMBRA (variante da elite): quando a tropa entra no alcance de uma TORRE
inimiga, ela fica 2 segundos sem poder ser escolhida pela artilharia. Tropa
inimiga continua vendo e batendo nela normalmente: é furtividade contra
ARTILHARIA, não invencibilidade. O corpo fica com 50% de alpha durante a
janela para deixar o efeito legível.

O nascimento apenas guarda a duração; o prazo começa na primeira checagem de
alcance já existente das torres. Cada rotina especial que monta sua própria
lista de alvos reaproveita a mesma checagem O(1), sem varredura nova.
```

<a id="should-execute"></a>
## `should_execute`

```
GUME (variante da elite): golpe que ENCERRA. Chamado DEPOIS do dano do
golpe: se o alvo sobreviveu com vida <= variant_execute_ratio (0,3) da
máxima, o combate mata ele na hora (TroopCombatDamage._execute_group, sem
passar pela defesa). Não é dano a mais no papel — é tempo: o elite não
gasta outro ciclo pra terminar o serviço. Se a tropa ainda tem a chave
`variant = "gume"`, mas não recebeu o campo derivado `variant_execute_ratio`,
o limite volta ao valor de 0,3. Assim, a chave da variante basta para
preservar a execução se esse campo derivado estiver ausente.
```

<a id="bloco-7"></a>
## `bloco-7`

```
(OBSOLETO desde 2026-09-26 — execução não passa mais pela armadura, ver should-execute.)
Exatamente o HP que falta, nem um ponto a mais: o extra e somado ao golpe
e passa pela MESMA reducao de armadura (quem recebe e _damage_group, que
nao sabe que isto e uma execucao). Duas consequencias, as duas de
proposito:
 - contra alvo MUITO blindado (o teto e 95%, ver
   TroopCombatDamage.DEFENSE_REDUCTION_HARD_CEIL) a execucao pode nao
   fechar e deixar um fiapo. Preferimos isso a mandar dano com folga:
   o excedente TRANSBORDARIA pro proximo membro (o laco de _damage_group
   continua gastando o que sobrou), virando um cleave escondido que
   ninguem pediu.
 - contra alvo sem armadura ela fecha sempre, que e o caso normal.
```

<a id="drop-debris"></a>
## `drop_debris`

```
ENTULHO (variante do melee_base): o corpo NÃO some limpo — fica no chão
atravancando a lane por poucos segundos. É atraso, não muro: a duração
curta é o ponto (ver o comentário da variante em TowerStats), porque um
bloqueio longo trava a marcha do jogo inteiro, que é justamente o que o
usuário não quis.

Guardado em game.variant_debris (lista simples de {x, lane, team, until}),
nunca em game.troops — entulho não é tropa: não tem vida, não é alvo, não
conta pra lotação da lane e não aparece pra nenhum sistema além da marcha.
```
