# hero_house — as CASAS dos heróis (2026-09-29)

Pedido dele (4 das 11 ideias): casa FIXA (sem trocar), mana só em casa, casa com a cara
do herói, casa que cresce, casa que se lê.

- **Casa fixa** (`hero_base_tuning.split_homes`): azul no vão de cima
  (`center_home_cell` 6,1), vermelho no vão de baixo (`red_home_cell` 6,6). Tudo que
  pergunta a casa passa por `HeroBase.home_cell` (nascer, voltar, ULT, skill).
  `split_draw_offset` puxa o herói pro lado da lane (o vermelho espelha o y).
- **Mana só em casa** (`hero_mana_tuning.home_only`, default no script — o .tres dele
  ficou intocado): a barra só enche com o herói na célula da casa, sem ordem nem
  caminho (`HeroMana.resting`). Motivo: "tô usando muito skill e ataque... o ouro
  passa de 100 e eu não uso".
- **Arte** (`tuning/hero_house_tuning.tres` → `art`): 1 casa por herói, PixelLab
  Pixen 48×48 (créditos no fim; o resto chega dia 04-10): `ui/casas/casa_<herói>.png`
  (orc, vampire, infernal, slime, religiosos). Natureza/Reino Humano sem casa ainda.
- **Casa que cresce**: `stage_turns` (7, 14) e `stage_scale` (0,8 / 0,9 / 1,0) — por
  enquanto a MESMA arte crescendo; `art` aceita [barraca, cabana, forte] por herói
  quando tiver arte.
- **Casa que se lê** (desenhada por código, `hero_house_layer.gd`): LUZ quente =
  mana cheia; FUMAÇA = skill pronta (efeito fora do ar + recarga corrida, contada
  pela própria camada); BANDEIRA do time = ULT guardado. Offsets no .tres.
- Camada z 3 (acima da tropa, abaixo do herói). Estado a 20 Hz; só a fumaça anima.
- A casa de cima encosta no relógio do meio do topo — ajustar `offset`/`art_scale`.

Não conferido rodando. Backup parcial em `../backups/casas-ataque-topo-2026-09-29/`.

## lado-a-lado

2026-09-29 (conferido em foto, clone + bancada HouseShot só no clone): herói à
ESQUERDA e casa à DIREITA no mesmo vão, os dois no meio dele. Um ajuste por time
(`split_draw_offset` / `_red` no hero_base_tuning; `offset` / `offset_red` no
hero_house_tuning) porque o corpo do herói sobe da célula e espelhar não centraliza.
Casa `art_scale` 0,95 com `stage_scale` 0,85/0,93/1,0.

## casa-do-nivel

2026-10-01 (XP do herói, ver `match__hero_xp.md`): a casa cresce no NÍVEL do herói, não
mais na virada — `stage_by_hero_level` + `stage_levels` (2, 4): nv1 barraca, nv2-3 cabana,
nv4 forte. Só com o relógio isso cai nas viradas 5 e 15 (antes 7 e 14); quem bate chega
antes. O rival lê de longe "herói forte ali". Desligado = `stage_turns` de antes. A casa
também desenha a PLACA DE NÍVEL (`heroes__base__hero_level_plate.md`).
