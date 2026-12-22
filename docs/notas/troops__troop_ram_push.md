# Notas de `scripts/troops/troop_ram_push.gd`

<a id="cabecalho"></a>
## `cabecalho` — O EMPURRÃO DO ARÍETE e o trilho de x (2026-09-17)

Saiu do pente fino do movimento ("a variante de PORRADA que empurra os
inimigos"). Três furos, os três no mesmo trilho de `knockback_*` que o
Míssil do Lich, o recuo do Diabrete e o ultimate já usavam.

─── 1. INVESTIDA PÓS-VITÓRIA SEM VITÓRIA ───
A investida (`POST_WIN_CHARGE_SECS`, 1,7x por 1,6s) dispara quando a tropa
"deixa de estar travada" depois de brigar >= 0,6s — a premissa era que o
inimigo da frente MORREU. O empurrão também destrava: o alvo sai de 0,78 e os
DOIS corriam 1,7x um contra o outro depois de cada golpe (o empurrado também,
porque a briga dele acabou do mesmo jeito). Lia como tranco aleatório.

Agora `push` carimba `post_win_void_at` nos dois, e
`TroopMovement` só dá a investida se a briga começou DEPOIS do último
empurrão (`voids_charge`). Golpe do aríete que MATA não passa por `push`
(`_apply_ram_impact` sai antes com o alvo morto), então vitória de verdade
continua dando investida.

─── 2. GOLPE NO MEIO DO DESLIZE ───
O laço de combate não olhava `knockback_*`: o empurrado podia começar um
golpe enquanto voava pra trás (anda E bate). `sliding` segura o golpe até o
deslize acabar; o relógio de ataque continua correndo (com teto no ciclo), por
isso o recuo do Diabrete não perdeu cadência.

─── 3. ROUBA-POSTO TELEPORTAVA ───
A troca da elite com o porrada escrevia o `x` direto — até ~1,9 célula num
quadro. Agora os dois DESLIZAM por `slide` (0,18s,
`TroopMovement.POST_STEAL_SLIDE_SECONDS`). E a elite não rouba posto se já
estiver brigando: entre um golpe e outro ela largava a própria luta pra tomar
a do vizinho a cada 1,2s.

─── REDE ───
`post_win_void_at` é decisão do host: está em `NetMatch._SKIP_KEYS`.

<a id="imunidade"></a>
## `imunidade` — STUN LOCK DO ARÍETE (2026-09-21)

Relato do usuário: "quando ela empurra com hit, faz com que a tropa inimiga
não reaja e não bate... stun lock". Era isso mesmo: `_apply_ram_impact`
empurrava a CADA golpe que acertava, e o empurrado gastava a janela inteira
voltando 0,7 célula (e sem poder golpear no deslize, regra 2 acima). Ele
apanhava do começo ao fim sem nunca revidar.

Agora `push` carimba `ram_immune_until` na vítima, e `_apply_ram_impact` sai
antes se ela ainda estiver imune — o dano continua saindo, só o empurrão
espera. A imunidade acaba em qualquer um dos dois casos:

- a vítima ACERTA um golpe (`note_attack_landed`, chamado no impacto de
  qualquer tropa em `TroopCombat`) — teve a vez dela, pode levar empurrão de
  novo. É isto que garante a alternância empurra / revida / empurra;
- passou `ram_recover` (`TOWER_VARIANTS.melee_base.ariete`, 0,6s) — teto pra
  quem não consegue revidar de jeito nenhum (mais lento, com medo, sem
  alcance) não virar imune permanente. Nesse caso o aríete volta a empurrar,
  mas no ritmo do knob, não a cada golpe.

`ram_immune_until` é decisão do host: entrou em `NetMatch._SKIP_KEYS`, ao lado
de `post_win_void_at`.
