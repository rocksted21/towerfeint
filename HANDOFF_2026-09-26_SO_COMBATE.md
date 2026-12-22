# HANDOFF — 2026-09-26 — Só combate, MENTIR fora, barra de mana

Leia isto antes de mexer em qualquer coisa. Resume uma noite inteira de
playtest + mudanças grandes de regra. Tudo foi entregue **sem rodar o jogo**
(quem testa é o usuário, no editor); cada mudança está atrás de uma CHAVE em
`.tres` e tem BACKUP em `../backups/`.

---

## 0. Resumo: FEITO / FALTA

**FEITO nesta noite**
- [x] Sem fase de planejar: jogo só de combate, ordem começa no meio da luta (APROVADO jogando)
- [x] Onda nova só quando a última tropa cai (já era assim desde 09-16; mantido)
- [x] Obra com 5 s de cast, barra de verdade na torre, fecha na hora
- [x] MENTIR (FEINT) removido do jogo (dormente por chave)
- [x] INTERROMPER pago com MANA (3 pips)
- [x] Barra de MANA: 5 pips, +1 a cada 5 s de combate
- [x] Painel fixo: OURO + MANA abaixo da engrenagem/relógio, "NÚCLEO x/30" em cima do núcleo
- [x] Plaquinha do pé do herói e barra vertical do núcleo removidas
- [x] Correção: `Lang.current` → `Lang.is_english()` no painel do Codex
- [x] Herói em campo testado e desligado (heróis "nulos")

**FALTA**
- [ ] Testar tudo acima junto (mana, painel, obra de 5 s, MENTIR fora)
- [ ] Escolher as 2 skills de cada herói (Orc, Infernal, Vampiro, Slime) — seção 7
- [ ] Botões das skills (custo 1 e 2 pips) + IA usando + online
- [ ] Decidir: skill vai sozinha no alvo ou arrasta pra mirar
- [ ] Botão INTERROMPER mostrar "custa 3" em vez do selo de carga
- [ ] Refazer o tutorial pro jogo novo (sem janela, sem MENTIR, com mana/skills)
- [ ] Ajustar números jogando: `seconds_per_pip`, `start_pips`, `cast_seconds`, `settle_seconds`
- [ ] Decidir se desfaz as velocidades de tropa que o Codex mudou (seção 8)
- [ ] Teste online em 2 máquinas

---

## 1. O que aconteceu (contexto)

1. **Playtest com um amigo** (nerd de RPG, 2 partidas antes). Ele:
   - não achou onde estava o OURO nem a barra de CARGAS DO INTERROMPER (a
     plaquinha embaixo do herói, vermelha, lia como "vida do herói");
   - não entendeu a barra de vida do núcleo (vertical, sem número);
   - a plaquinha tapava as tropas;
   - **mas** gostou do INTERROMPER e, depois de explicado, usou o MENTIR 3x
     e ganhou do usuário com ele.
2. Vai-e-volta de design (o usuário ficou frustrado, cogitou tirar o core):
   HUD estilo Street Fighter → 1 carga → herói em campo → "jogo burro" →
   FEINT de volta → **tira a fase de planejar** → obra de 5 s → **MENTIR
   fora de vez** → **barra de mana**.
3. O que ele aprovou jogando: **"MUITO MELHOR SEM O TURNO DO PLAYER... tirou
   uma complicação que eu nem sabia que existia"**.

## 2. Como o jogo está AGORA

- **Sem janela de decisão.** O mundo nunca para entre ondas. A virada é só o
  relógio das ondas: termina quando a última tropa cai/pontua
  (`CombatPhase`), respiro de `settle_seconds` (0,8 s) e a próxima onda
  (renda + leva das torres) começa.
- **Tudo se joga no meio da luta:** construir, evoluir, enviar, vender,
  capturar, INTERROMPER, ULTIMATE. A ordem selada começa em até 0,25 s.
- **Obra de 5 segundos:** o ritual enche uma barra de cast em 5 s com o herói
  do lado e fecha NA HORA (antes fechava no fim da onda). Sem limite de
  "1 obra por onda" — quem limita é o ouro. Captura disputada (os dois no
  mesmo alvo) ainda vai pro leilão na virada.
- **MENTIR (FEINT) FORA.** Não reoferecer. O usuário: *"esse mentir eu quero
  que tira... nossa conversa toda foi a respeito disso, do jogo tá
  complicado"*.
- **INTERROMPER fica**, pago com **MANA**.
- **Barra de MANA:** 5 pips, +1 pip a cada 5 s de COMBATE (mundo parado não
  conta), começa em 0. INTERROMPER custa 3. Skill 1 custa 1, skill 2 custa 2
  (skills AINDA NÃO EXISTEM).
- **Painel fixo** (o Codex escreveu, Claude ligou): OURO + MANA abaixo da
  engrenagem (azul) e abaixo do relógio (vermelho); "NÚCLEO x/30" em cima de
  cada núcleo. Sumiram a plaquinha do pé do herói e a barra vertical do
  núcleo.
- Herói: continua andando até a obra pra castar e dando a investida do
  INTERROMPER. ULTIMATE igual (herói desce pra lane como tropa).

## 3. Chaves (tudo reversível no Inspector)

| O quê | Arquivo | Valor atual | Pra voltar |
| --- | --- | --- | --- |
| Só combate (sem janela) | `tuning/turn_phase_tuning.tres` | `combat_only = true`, `lock_actions_in_combat = false` | `false` / `true` |
| Obra de N segundos | `tuning/turn_phase_tuning.tres` | `cast_seconds = 5.0` | `0` = fecha na virada |
| IA pensa a cada | `tuning/turn_phase_tuning.tres` | `ai_think_seconds = 2.5` | — |
| MENTIR | `tuning/interrupt_charge_tuning.tres` | `feint_enabled = false` | `true` |
| Cargas antigas | `tuning/interrupt_charge_tuning.tres` | `max_charges = 1`, `recharge_beats = 3` | (só valem com a mana desligada) |
| Mana | `tuning/hero_mana_tuning.tres` | `enabled = true`, 5 pips, 5 s/pip, INTERROMPER 3 | `enabled = false` volta às cargas |
| Painel fixo | `tuning/side_resources_hud_tuning.tres` | `enabled` (padrão true) | `false` volta a plaquinha |
| Herói em campo (testado e REPROVADO) | `tuning/hero_field_tuning.tres` | `enabled = false` | não ligar sem conversar |
| Respiro entre ondas | `tuning/combat_phase_tuning.tres` | `settle_seconds = 0.8` | subir se ficar corrido |

## 4. Arquivos novos desta noite

| Arquivo | O que é |
| --- | --- |
| `scripts/match/live_orders.gd` | SÓ COMBATE: a cada 0,25 s de jogo põe a ordem selada do azul, o cliente online, o boneco da aula ou a IA pra rodar |
| `scripts/rituals/ritual_cast_timer.gd` | Obra de 5 s: enche `project.progress` por tempo e chama `_complete_project` |
| `scripts/match/hero_mana.gd` + `hero_mana_tuning.gd` | Barra de mana; `InterruptCharges` virou fachada dela |
| `scripts/match/hero_field.gd` + `hero_field_tuning.gd` | Herói em campo (DESLIGADO) |
| `scripts/ui/side_resources_hud.gd` + tuning | Painel fixo (do Codex; corrigido `Lang.current` → `Lang.is_english()`) |

Pontos de pergunta na fachada (`arcane_feint_match.gd`), uma linha cada:
`hero_field_on()`, `feint_off()`, `feint_coached_out()` (agora também
responde ao MENTIR desligado). Vars novas: `hero_field`, `live_orders`,
`cast_timer`, `hero_mana`. Todos os módulos novos são **preload, não
class_name** (o editor fica aberto; class_name novo depende do cache).

Mudanças em arquivos existentes (todas com comentário de 1 linha + ponteiro):
`beat_cycle.gd` (`start_red_order` extraído do `commit_orders`, mesmo
comportamento), `match_bootstrap.gd`, `match_loop.gd`, `turn_phase.gd`
(`combat_only()`), `ritual_progress.gd`, `ritual_labels.gd`,
`interrupt_charges.gd`, `ai_brain.gd`, `ai_interrupt_watch.gd`,
`net_match.gd` (retrato: `hf_down`, `mana_b/mana_r`; recusa `feint*`),
`feint_affordability.gd`, `first_match_coach.gd`, `match_clock_dock.gd`
(sem a linha das máscaras), `turn_phase_dock.gd` (sem moldura-relógio),
`dockless_hud.gd`, `hero_plate_metrics.gd`, `hero_status_strip.gd`,
`core_health_bar.gd`, `MatchUI.gd` (monta o painel), `hero_lane_unit.gd`,
`hero_ultimate_system.gd`, `combat_phase.gd` (`settling()`).

## 5. Notas (texto completo, com o porquê)

- `docs/notas/match__live_orders.md` — só combate
- `docs/notas/rituals__ritual_cast_timer.md` — obra de 5 s
- `docs/notas/match__hero_mana.md` — mana + painel
- `docs/notas/match__interrupt_charge_tuning.md#feint-enabled` — MENTIR fora
- `docs/notas/match__hero_field.md` — herói em campo (reprovado)
- `docs/notas/ui__side_resources_hud.md` — painel do Codex

## 6. Backups (originais antes de cada mudança; cada um tem LEIA.md)

`../backups/heroi-em-campo-2026-09-26/`, `so-combate-2026-09-26/`,
`obra-5s-2026-09-26/`, `mentir-fora-2026-09-26/`,
`mana-e-painel-2026-09-26/`. O projeto NÃO usa git no dia a dia (o `.git`
tem um commit só, de 08-20).

## 7. Próximo passo combinado: SKILLS DE HERÓI

O usuário quer poder de herói ("é isso que o mundo gosta, herói forte").
Decidido: **2 skills + ULTIMATE**, pagas com a MANA (skill 1 = 1 pip,
skill 2 = 2 pips, custos já no `hero_mana_tuning.tres`). Botões no canto do
polegar, junto do INTERROMPER.

Ainda NÃO decidido (perguntar, com opções curtas):
- Quais skills cada herói tem. Propostas que reaproveitam arte existente
  (ele fechou a pergunta sem responder, não tome como aprovado):
  - ORC: GRITO (tropas perto largam a marcha e brigam com ele) + GIRO (dano
    em volta, golpe do GIRO DE GUERRA) — ou PUXÃO (efeito da caverna).
  - INFERNAL: BOLA DE FOGO (torre de alcance) + LAVA (poça do ultimate) — ou
    CORRENTE (cauda do demônio).
  - VAMPIRO: DRENO (fios de sangue curam ele) + ONDA DE SANGUE — ou CAIXÃO.
  - SLIME: GOSMA (poça que deixa lento) + CRIA (3 slime_cria) — ou CABEÇADA.
- Onde a skill cai: toque no botão = vai sozinha no grupo mais ameaçador
  (recomendado; ele já desistiu de mirar ULTIMATE no calor do combate), ou
  arrastar pro alvo.
- Ideia dele que ficou na mesa: skill de herói em TORRE (dano na torre do
  rival, cura na própria). Torres já têm vida.
- Ideia que eu propus e ele NÃO respondeu: herói fixo na base conjurando (não
  anda mais), INTERROMPER virando a skill de cancelar de cada herói. Não
  implementar sem ele pedir.

## 8. Pendências conhecidas

- **Nada foi rodado por Claude.** Parse pode ter erro que só o editor mostra.
  O usuário testou: herói em campo (reprovado), só combate (aprovado). Mana,
  painel, obra de 5 s e MENTIR fora ainda sem teste completo — o último
  retorno foi o erro `Lang.current` (corrigido).
- Painel: conferir se OURO+MANA (106 px) cabe entre a engrenagem e o
  "NÚCLEO x/30" sem encostar.
- 15 s de combate pro primeiro INTERROMPER (mana começa em 0) — ajustar
  `start_pips` / `seconds_per_pip` se demorar.
- **Tutorial** (`first_match_coach.gd`) foi escrito pra janela de decisão e
  pro MENTIR: agora as etapas aparecem no meio da luta, e a aula fecha no
  FINALE logo depois do INTERROMPER. Precisa de outra passada.
- Botão INTERROMPER ainda mostra os selos de carga (agora "tem 3 pips?"
  como 1 selo). Pode virar "custa 3" no próprio botão.
- Online: não testado em 2 máquinas. Toque do cliente dado no instante exato
  da troca de onda é descartado pelo host.
- **O Codex mexeu no projeto vivo nesta noite** (sem o usuário querer):
  além do painel, trocou velocidades em `scripts/data/tower_stats.gd`
  (`move_speed_scale` 0.95 e 0.6 → 1.0) e `scripts/data/troop_registry.gd`
  (Gnoll de Pedra e Corpo do Vampiro 0.6 → 1.0). Perguntei se desfazia;
  sem resposta. Antes de editar, conferir arquivos com mtime recente que não
  são seus.

## 9. Como falar com ele (da memória)

- Respostas CURTAS (3-5 linhas). Ele não lê bloco longo.
- Quer IDEIAS que mudam/simplificam o jogo, não diagnóstico do que existe.
- Uma decisão por vez; perguntas com opções curtas.
- Nunca abrir o Godot (o editor dele fica aberto; duas instâncias corrompem o
  cache). SmokeRun só num clone isolado e com permissão.
- Letra grande (celular), texto curto na tela, nada de unicode na fonte pixel.
- Toda mudança de regra: atrás de chave no `.tres`, backup, nota em
  `docs/notas/`, comentário de 1 linha no código.
