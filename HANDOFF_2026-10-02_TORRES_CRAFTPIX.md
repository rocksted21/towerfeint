# HANDOFF 2026-10-02 — Torres de CraftPix (receita) + o que falta

## A receita (como as torres da Natureza foram feitas, sem PixelLab)

**Torre = a TROPA CraftPix do slot + PEÇAS de um pack de objetos atrás/embaixo dela.**

1. **A tropa da torre TEM que ser a mesma que ela solta.** Ver
   `MatchConfig.HERO_ROSTERS[<herói>][<slot>]` (a torre solta essa tropa,
   `TowerState._tower_troop_type`). Os níveis 1/2/3 do pack da tropa viram
   N1/N2/N3 da torre. A tropa já vem com idle e ataque em 4 direções.
2. **Ler a folha antes de mapear direção.** Abrir o `_Attack_full.png` e ver qual
   linha olha pra onde. Mobs CraftPix (Ent, Planta, Rato...): 0 sul, 1 norte,
   2 esquerda, 3 direita. Espadachim: 0 sul, 1 esquerda, 2 direita, 3 norte.
   Achar o quadro do golpe (onde aparece o risco) = quadro de contato.
   Conferir se a folha não está VAZIA (o ataque do Espadachim 7-9 é vazio; usa `attack_normal`).
3. **Escolher peças** num pack de objetos que já existe (`tilesets/...` ou
   `~/Projetos Rocksted/Baixados/Craftpix`). Tamanho alvo (1 grid = 32 px, nunca escalar):
   BASE e ELITE ~32 px de largura; ALCANCE até 64; ESPECIAL até 96.
4. **Prévia antes de gravar**: config nova + `--so-previa --previa saida.png`.
   Mostrar ao usuário na grade de 32 ao lado do campanário. Só grava depois do OK.
5. **Gravar**: rodar sem `--so-previa`. Gera estrutura PNG, projéteis e as 4 cenas
   `scenes/torres/Torre_<Herói>_<Slot>.tscn` (pé no y=0, centro da célula de baixo).
6. **Código**: 4 tunings `tuning/<herói>_<nome>_tuning.tres` (OrcBruteSwingTuning,
   `sprite_node_name = "Torre"`, contato do passo 2) e uma linha em
   `TowerSystem.troop_towers` (`scripts/towers/tower_system.gd`). O ataque já é
   genérico: `scripts/towers/troop_tower.gd`, sem `if hero ==` novo.

Ferramentas: lib `tools/torre_craftpix.py`; configs de exemplo
`tools/monta_torres_natureza.py` e `tools/monta_torres_reino_humano.py`.
Rodar de `new-game-project/`. Nota: `docs/notas/towers__troop_tower.md`.

## Feito hoje (nada rodado no Godot)

- Natureza: torres + skill CASCA (`hero_skill_bark.gd`, `bark_thorns.gd`).
- Reino Humano: torres gravadas (prévia aprovada) e ligadas no `troop_tower.gd`.
- Bug corrigido: `Swordsman7a9.tscn` apontava pra folha de ataque vazia.
- Backups: `../backups/natureza-torres-2026-10-02/`, `../backups/reino-humano-2026-10-02/`.

## Feito depois (mesma data, outra conta — nada rodado no Godot)

- **Reino Humano no jogo, SÓ GM** (igual à Natureza): `MatchConfig.HERO_IDS`,
  `HeroUnlocks.ADMIN_GATE`, chip EM TESTES (`hero_stage.TESTING_HERO_IDS`), régua de
  torre (`tower_baseline_tuning.applies`), tag "Escudos" + sabor no card. FORA de
  `AI_HERO_IDS` de propósito.
- **Corpo do herói na lane**: `scenes/herois/ReinoHumano/reino_humano_hero.tscn`
  (Espadachim nv1 reordenado por `tools/monta_heroi_reino_humano.py` +
  `tools/build_hero_anim_scenes.py reino_humano`), impacto no 6º quadro. O
  tabuleiro continua lendo a folha do pack. Nota `data__hero_avatar_art.md#reino-humano`.
- **Skill ESCUDO REAL**: `hero_skill_royal_shield.gd` (molde CASCA),
  `scripts/troops/royal_shield.gd` (absorve no `_damage_group`, logo depois da bolha
  do Orc), `hero_royal_shield_marks.gd` (fio + bolha dourada + brasão), grupo
  "Escudo Real (Reino Humano)" no `hero_skill_tuning` (50% da vida, 12 s),
  ícone `ui/icones/botoes_ui/reino_humano/skill.svg`. Nota
  `docs/notas/heroes__hero_skill_royal_shield.md`.
- Backup do antes: `~/Projetos Rocksted/backups/reino-humano-gm-escudo-2026-10-02/`.

## Falta (em ordem)

1. **Abrir o editor** (ele importa o SVG e os PNGs novos sozinho) e testar com a
   conta GM: Reino Humano na 2ª página da seleção, skill ESCUDO na partida.
2. **Roster da Natureza** não bate com a arte (ver nota `#roster-natureza`).
3. **Nomes** dos heróis da Natureza e do Reino Humano (`HERO_DISPLAY_NAMES`) — usuário escolhe.
4. Reino Humano ainda sem: arte própria de herói (Espadachim é provisório), núcleo,
   casa, ULT, hino/falas, ícones do dock (tudo cai no genérico, como a Natureza).
