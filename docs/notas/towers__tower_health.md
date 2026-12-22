# Notas de `scripts/towers/tower_health.gd`

<a id="cabecalho"></a>
## `cabecalho`

VIDA e ESCUDO da torre (2026-09-26), a outra metade do core novo "herói ataca
torre" (ver `towers__tower_assault.md`). Até esse dia torre não tinha vida
nenhuma — só tropa e núcleo tomavam dano.

- Vida é FRAÇÃO (0..1), guardada só pras torres feridas: torre cheia não
  ocupa nada, e o retrato online só leva as marcadas.
- Só torre de JOGADOR de pé e no lugar tem vida: Forja, neutra conquistada e
  torre ENVIADA ficam fora (`can_be_hit`).
- **Quem tira vida hoje é só o herói** (ATACAR). Tropa não bate em torre.
- Limpeza (torre vendida/enviada/caída) a cada 0,5 s, nunca por quadro.

### ESCUDO

Opção nova no anel da torre SUA (4ª vaga, a 180°). **2 de mana, sai na hora**,
o herói não anda. Enquanto vale, a torre não toma dano nenhum: o herói rival
segue batendo (faísca e tudo) e perde tempo. Escolhido pelo usuário contra a
alternativa "expulsar o herói", que viraria um INTERROMPER mais barato.

O custo mora em `tower_assault_tuning.tres -> shield_cost`, não no
`hero_mana_tuning.skill_2_cost` (que continua sem uso, era da ideia de skills).

O cliente online pede com `client_send_tower_shield`; o host aplica na hora
(`_on_order_received`, ação `tower_shield`, fora da fila de ordens — igual
ao ultimate).

<a id="ruina"></a>
## `_fall` (ruína)

Torre a zero: onda na cor do dono + poeira do pedregulho (as duas pelo
`HeroUltimateFx.spawn`, que grava pro cliente), som do impacto do pedregulho
do Gnoll, e `TowerSell.demolish` — o mesmo desmanche da venda, sem troco.
Antes disso some qualquer obra/ordem que o DONO tinha naquela torre (evoluir,
vender, enviar), senão o ritual fecharia numa torre que não existe.

Não fica desenho de ruína: a casa volta a ser chão livre do dono.

<a id="desenho"></a>
## Desenho (`scripts/rendering/tower_health_layer.gd`)

Camada z 8 (a mesma das barras de tropa). Barra no PÉ da torre, SEMPRE à vista desde que ela nasce (pedido 2026-09-26, `bar_always`); antes só com ela
ferida; borda azul-clara com escudo. Bolha `FX/spr_shield.png` em cima da
torre, pulsando. Dorme sem torre marcada; acordada, redesenha pelo portão de
20 Hz (`UiRefresh`) — regra de ouro 2 do CLAUDE.md.

### ROMPER no lugar da barra (2026-09-29)

A conta do lugar da barra virou `bar_point()` (estática): a barra do ROMPER
(`scripts/ui/card_hand/romper_bar.gd`) usa a mesma pra cair em cima dela. Com a
torre do rival EVOLUINDO, a barra de vida dela não é desenhada enquanto a do ROMPER
está à vista (`board_ring.card_hand.covers_cell`); a bolha do escudo segue.

### Onde a barra mora (achado rodando, 2026-09-26)

A 1ª versão media o "pé" pelo FOOTPRINT (`_footprint_cells_for_target`), que é
a zona de construção inteira (duas fileiras) e desce bem abaixo da arte: nas
torres da fileira de baixo a barra saía da tela e o usuário via "não aparece".
Agora o pé é `tower_system._tower_visual_position` (a mesma conta que posiciona
o nó da torre) + `bar_offset` (0, -2), conferido em foto no clone.

### Efeito do escudo (2026-09-26)

A bolha parada (`FX/spr_shield.png`) saiu (`shield_bubble` vazio): o usuário
escolheu a MESMA aura animada do escudo das tropas,
`scenes/Tropas/Shared/ShieldAuraEffect.tscn` (`shield_fx_scene`), escala 1.2 e
14 px acima do pé, conferida em foto no clone. Nasce/morre na camada a 20 Hz,
só quando o escudo muda. No cliente online vale igual (lê `t_sh` do retrato).

<a id="regeneracao"></a>
## Regeneração lenta (2026-09-26, pedido: "regeneração base de vida das torres... lenta")

`regen_per_second` (grupo Vida do `tower_assault_tuning.tres`), 0.01 = 1% da
vida por segundo: uma torre a 50% volta a 100% em ~50 s, e um ataque inteiro
(6 s, -50%) rende ~6% de volta durante a pancada. `0` desliga. Roda no `tick`
do host; o cliente recebe pelo `t_hp`. Backup: `../backups/escudo-arremessado-2026-09-26/`.

<a id="vida-por-nivel"></a>
## Vida por nível (2026-09-28, pedido: "vamos fazer as torres terem mais vida ao upar")

`life_lv1` / `life_lv2` / `life_lv3` (grupo Vida do `tower_assault_tuning.tres`),
padrão **1.0 / 1.5 / 2.0**: quantas "vidas de nível 1" a torre tem. Com
`attack_damage` 0.5 isso dá **2 / 3 / 4 ataques** pra derrubar (sem contar
regeneração e escudo). Regra pro jogador: cada nível aguenta +1 ataque.

- Motivo: antes a vida era só %, então a especial nível 3 (120 de ouro) caía
  com os mesmos ataques da base nível 1 (20) — todo mundo ia bater só na mais
  cara e evoluir virava castigo.
- A vida continua guardada como FRAÇÃO; quem faz a conta é `damage()`, que
  divide a pancada por `level_life(cell)`. Barra, retrato online (`t_hp`) e
  cliente não mudaram.
- **Evoluir soma o aumento completo da vida máxima à vida atual** (pedido
  2026-10-01): cada nível dá +50 pontos imediatamente ao concluir o ritual.
  Torre a 30/100 vira 80/150; a 80/150 vira 130/200. Torre cheia continua
  cheia. `ritual_progress.gd` chama `level_up()` após gravar o novo nível;
  a fração interna e o retrato `t_hp` continuam no mesmo formato. A regra
  anterior de manter a porcentagem foi substituída. Não altera vida ao
  iniciar, cancelar ou interromper a evolução.
- Especial NÃO ganha vida extra por ser especial (conversa de 09-28): o que
  ela custa já aparece no nível.
- A regeneração é em PONTOS de vida, não % (corrigido 09-28, pedido dele):
  `regen_per_second` é fração de uma torre NÍVEL 1; a nível 3 enche a barra na
  metade da velocidade.
- IA: "mais ferida" passou a ser vida DE VERDADE (`life × level_life`).

Backup: `../backups/vida-por-nivel-2026-09-28/`. Não conferido rodando.

### Regen só fora de briga (2026-09-28)

`regen_delay_seconds` 8: cada pancada (inclusive no escudo) zera o relógio `_since_hit`; a torre só recupera depois de 8 s sem apanhar. Assim 2 ataques seguidos derrubam a nível 1. Host calcula; cliente recebe a vida pelo `t_hp` (nada novo no retrato).

### Regeneração desativada (2026-09-29)

Com `regen_per_second = 0` em `tower_assault_tuning.tres`, torres não recuperam
vida. A lógica `_regen()` continua no código, dormente; o valor anterior era
`0.01` da vida de uma torre nível 1 por segundo, após 8 s sem apanhar.

Backup da alteração de 2026-10-01: `../backups/vida-fixa-no-upgrade-2026-10-01/`.
Validação local: bancada temporária no Godot 4.7.2, instanciando `cena2` e
concluindo os rituais reais, passou para 30/100 → 80/150 → 130/200, dano
após evolução, limite de nível, torre cheia e `t_hp`. Sem playtest online
em dois aparelhos.
