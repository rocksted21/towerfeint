# Notas de `scripts/rituals/ai_hero_skill.gd`

<a id="cabecalho"></a>
## `cabecalho`

2026-09-28, pedido dele: "atualize a IA pras mudanças das ações". A IA nunca
usava a SKILL do herói (TAMBOR/ENCANTO/CHAMADO/FUSÃO) — só o botão do jogador
existia. Agora, a cada pensada dela (`live_orders._try_red`, 2,5 s), ANTES do
ataque à torre e da escolha de sempre:

- mesma recarga do botão (`hero_skill_button.gd`): com `start_on_cooldown` a
  conta só começa na virada seguinte à primeira; depois de usar, espera o
  efeito acabar (`HeroSkills.effect_active`) e só então conta o `cooldown(team)`;
- recarregada + `HeroSkills.can_use("red")` (herói livre em casa, combate
  rodando) → rola `ai_skill_chance` (0,4) e chama `HeroSkills.use("red")`, que já
  escolhe o alvo sozinha e solta o balão da fala.

Chaves no `hero_skill_tuning.tres`, grupo IA: `ai_uses_skill`, `ai_skill_chance`.
Só na partida contra a IA (online o vermelho é gente; aula usa o boneco).

Na mesma passada: `ai_brain._add_send_options` para quando o jogador não tem
ENVIAR (`board_ring.send_offered()`, que lê `send_in_ring`). Caldeirão/PREPARAR:
a IA nunca usou, nada a mudar. INTERROMPER já cobra mana pelo `can_spend`.

<a id="chamado-trava"></a>
## CHAMADO da IA encadeava no fim da virada (2026-10-01)

Relato dele: "skill do Zarak parece estar bugando o jogo quando usa no finalzinho... o jogo fica
parado um tempo esperando... a tropa demora pra sair do spawn e andar até a torre inimiga".

Não era trava de código: era a regra somada. A virada só fecha quando a última tropa cai ou
pontua (combat_phase.gd). Cada CHAMADO solta 1 tropa na BORDA da IA (col 12), que atravessa o
campo sozinha a 1 célula/s (~12 s). Skill custa 1 mana sem recarga (`hero_mana_tuning.skill_cost`),
então com mana guardada a IA soltava de novo assim que o Zarak voltava pra casa (~6 s) — cada
tropa nova reabria a espera. O teto era só o `max_seconds` (60 s) do combate.

Trava (só IA, só CHAMADO), no grupo IA do `hero_skill_tuning.tres`:
- `ai_call_needs_enemy_troops` (true): só chama com tropa azul viva em campo (fora herói).
- `ai_call_max_per_turn` (1): teto por virada, conta zera quando `game.beat` muda.
O jogador continua podendo chamar quando quiser. Sem teste rodando.

## Teto de usos removido — 2026-10-01

Pedido do jogador: não limitar quantidade de usos, já há custo em mana.
`ai_call_max_per_turn = 0` no Resource e no default: CHAMADO da IA não tem
teto numérico por virada. Continua usando as condições comuns de herói
livre/mana e a escolha automática de alvo. ULT do jogador já estava com
`ultimate_unlimited = true` no tuning de mana.
# Escolha estratégica — 2026-10-01

Os cinco heróis passam a usar `ready()` e `use_at(band)` pelo diretor da IA.
Ele avalia os alvos e compara o valor com as demais ações. `try_use()` mantém
o sorteio anterior nos modos de fallback. A recarga, mana e condições do
CHAMADO permanecem compartilhadas. Ver [IA por herói](rituals__hero_ai.md).
