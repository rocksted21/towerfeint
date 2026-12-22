# orc_bastion_guard.gd — bolha do guarda-costas (Totem do Orc, melee_base)

2026-09-16, pedido do usuário: a armadura que o Totem jogava em rodízio em todo
disparo poluía a tela. Saiu. O escudo continua NA MÃO da torre, ricocheteando
nos inimigos; o que vai pro aliado agora é UMA bolha por virada.

- **Quem recebe:** a tropa aliada de MAIS VIDA (total do grupo) no alcance da
  torre. Duas torres base escolhem tropas diferentes (ignora quem já tem bolha
  ou tem uma voando pra ela).
- **Quando:** no início de `_orc_bastion_fire`, na cadência normal da torre;
  depois que arremessou na virada (`game.beat`), a torre para de procurar.
  Busca no máximo a cada `scan_interval` (0.5s) — regra do usuário: nada de
  varrer tropa por quadro. ATUALIZADO 2026-09-18 (pedido do usuário: "ta
  demorando pra dar o buff"): antes `try_throw` só era chamado dentro de
  `_orc_bastion_release`, ou seja, só DEPOIS do windup inteiro da animação de
  ataque do escudo terminar — e nem chegava a rodar se não houvesse inimigo
  no alcance, porque `_orc_bastion_fire` retorna cedo (`first < 0`) antes de
  disparar o ataque. A bolha ficava refém de ter alguém pra atacar. Agora
  `guard.try_throw` roda ANTES dessa checagem, então a bolha sai assim que a
  torre teria disparado, com ou sem inimigo em vista.
- **Vida extra:** `hp_bonus_pct_by_level` = 33 / 66 / 100% da vida máxima do
  grupo. BALANCEADO 2026-09-21 (pedido do usuário: o buff de defesa estava
  forte demais) — era 50 / 100 / 200%, ou seja, o nv3 triplicava a vida
  efetiva da tropa mais gorda toda virada. Agora o teto é dobrar. Não é "anula N golpes" (descartado: DoT quebrava fácil demais). A
  bolha bebe o dano depois da armadura e da maldição, antes da vida.
- **Provocação:** com bolha viva, `TowerDamage.prefer_marching(_troops)` devolve
  só quem tem bolha — toda torre inimiga que passa por esse funil só mira nela.
  Efeito colateral aceito: torre que acerta "todos da janela" acerta só ela.
- **Ao estourar:** nv2 fica com 25% de redução, nv3 com 35% + empurra inimigos
  num raio de 48px (`TowerDamage._apply_tower_stagger`).
- **Visual:** buff `"guard"` → `troop_visuals` pendura o ShieldAuraEffect; o
  voo usa a mesma cena no arremesso em arco.
- **Online:** estado mora nos campos da tropa (`guard_hp`, `guard_cell`,
  `guard_level`, buff `guard`), que já vão no retrato. O voo passa por
  `record_projectile`. O puff do estouro NÃO é gravado (só host vê).
