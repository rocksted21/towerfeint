# HANDOFF — 2026-09-26 (noite) — Herói ataca torre + escudo

Continua o `HANDOFF_2026-09-26_SO_COMBATE.md` (ler antes). Tudo atrás de chave
em `.tres`, com backup em `../backups/` e nota em `docs/notas/`.

## 1. O core novo (decidido com o usuário, uma pergunta por vez)

Depois de tirar MENTIR e a fase de planejar, ele ficou "sem rumo". O rumo:

- **Tropa ataca o núcleo. Herói ataca a torre.**
- **ATACAR (1 mana):** tocar na torre inimiga abre o ANEL (o mesmo do
  evoluir) com ATACAR. O herói anda até lá e bate **6 s**, tirando **metade da
  vida**. SEM barra de "carregando" e SEM time stop ("muita informação").
- **ESCUDO (2 mana):** 4ª opção no anel da SUA torre (à esquerda). Sai na
  hora, torre sem dano por **6 s**. Herói rival segue batendo e perde tempo.
- **INTERROMPER (3 mana):** continua só cortando OBRA. Não corta o ataque.
- **Torre a zero = ruína:** some, para de soltar tropa, a casa volta livre
  pro DONO construir o que quiser (cada um só constrói do seu lado).
- Anel da torre inimiga vai ganhar mais opções no futuro; hoje só ATACAR.

## 2. FEITO nesta noite

| O quê | Onde |
| --- | --- |
| Vida da torre + ESCUDO + ruína | `scripts/towers/tower_health.gd` |
| Ataque do herói (NÃO é ritual: sem andaime, INTERROMPER não pega) | `scripts/towers/tower_assault.gd` |
| Barra de vida SEMPRE visível no pé + aura do escudo | `scripts/rendering/tower_health_layer.gd` |
| IA ataca a torre mais ferida (35%/pensada, guarda 2 de mana) | `scripts/rituals/ai_tower_assault.gd` |
| IA ergue ESCUDO quando você bate (60%, após 1,5 s) | `scripts/rituals/ai_tower_shield.gd` |
| Todos os números + chave geral | `tuning/tower_assault_tuning.tres` (`enabled`) |
| Barra de progresso das obras voltou (a cena `CastRing.tscn` perdeu BarBg/BarFill em 09-13; agora o código cria) | `scripts/effects/cast_ring.gd` |
| Caldeirão = **+5 OURO fixo**, barra de 5 s na panela, nada anula | `hero_prepare.gd`, `hero_base_tuning.tres` (`fixed_gold`, `brew_seconds`; 0 = 3 preparos antigos) |

Ligações pequenas (1 linha + comentário): `ritual_orders.gd`,
`ritual_targeting.gd`, `order_planning.gd`, `ritual_labels.gd`,
`board_ring*.gd`, `net_match.gd` (retrato `t_hp`/`t_sh`/`asl_b`/`asl_r`,
ação `tower_shield`), `render_heroes.gd`, `match_effects.gd`,
`match_bootstrap.gd`, `match_loop.gd`, `live_orders.gd`, `arcane_feint_match.gd`.

Notas: `docs/notas/towers__tower_assault.md` (inclui §IA),
`towers__tower_health.md`, `effects__cast_ring.md#barra-por-codigo`,
`heroes__base__hero_prepare.md#ouro-fixo`.
Backups: `../backups/ataque-torre-2026-09-26/`, `../backups/barra-e-caldeirao-2026-09-26/`.

**Conferido rodando (clone isolado, com liberação):** barra de vida no pé da
torre (a 1ª versão caía fora da tela), barra parcial com torre ferida, aura
do escudo, `AiTowerAssault.pick` devolvendo ordem. **Não conferido rodando:**
o ciclo completo jogado (herói andar, bater, torre cair), caldeirão, obra com
barra, online.

## 3. FALTA / pendências conhecidas

- [ ] Ele testar jogando: ataque até a torre cair, escudo, IA atacando/defendendo, caldeirão, barra das obras.
- [ ] Balancear jogando: `attack_seconds`, `attack_damage`, custos, `ai_*`, `seconds_per_pip` da mana.
- [ ] Online em 2 aparelhos (escudo do cliente vai por `client_send_tower_shield`).
- [ ] Tocar na torre do rival abria a ficha dele; agora abre o ATACAR.
- [ ] Evoluir NÃO cura a torre (não decidido).
- [ ] Botão INTERROMPER ainda mostra selo de carga (pode virar "custa 3").
- [ ] Tutorial (`first_match_coach.gd`) ainda é da janela de decisão/MENTIR — refazer pro jogo novo.
- [ ] `hero_mana_tuning.skill_1_cost/skill_2_cost` ficaram sem uso (o ESCUDO tem custo próprio).
- [ ] Pendência antiga: Codex mexeu em velocidades (`tower_stats.gd`, `troop_registry.gd`) — desfaz ou não?
- Godot "zumbi" de outra sessão (Duelo Feint, `--headless --script`) rodando há 14 h+ — ele decide se mata.
- Clone de bancada em `/private/tmp/.../scratchpad/tf_bar` (pode apagar).

## 4. Ideias pro próximo passo (propostas, NÃO aprovadas)

1. **Anel da torre inimiga com 2ª opção** — ex.: SAQUE (bate menos, rouba ouro) ou ATAQUE FORTE (2 mana, tira mais). Ele já disse que o anel vai ter mais opções.
2. **Cada herói bate diferente na torre** — mesmo verbo, sabor por herói (Gorlas batuca o TAMBOR e as tropas perto aceleram enquanto ele bate; Vampiro cura com a pancada; Infernal deixa a torre queimando; Slime deixa a torre lenta pra atirar). Dá identidade sem botão novo.
3. **Evoluir cura a torre** — dá motivo pra evoluir torre ferida e contra-jogo pro ataque.
4. **Ruína com desenho** (escombro na casa até construir de novo) — "coisinha bonita" que vende.
5. **Torre caindo = momento** — tremida de tela curta + som grande + moedinha pro atacante.

## 5. Como falar com ele

Respostas curtas (3-5 linhas), uma decisão por vez com opções curtas, ideia
nova e não diagnóstico. Não abrir o Godot sem pedir (bancada só em clone
isolado, com liberação). Toda regra nova: chave no `.tres`, backup, nota em
`docs/notas/`, 1 linha de comentário no código.
