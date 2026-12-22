# Torre_Slime_MeleeEspecial (ELITE) — os 3 níveis (2026-09-12)

Primeira torre feita pelo caminho `create_image_pro`, e o método mudou por
causa de dois erros medidos nesta conversa. Ler antes de fazer a de ALCANCE.

## 1. `create_image_pixflux` NÃO tem entrada de estilo

As 3 primeiras tentativas saíram fora de tom porque o pixflux só aceita
`init_image` (que copia a FORMA, justamente o que não se quer entre tipos) e
prompt. Medindo "vermelho vivo" na madeira: base 53%, as geradas 13-32%.

**`create_image_pro` aceita `style_image_url` + `style_copy`.** Passando o
`corpo.png` da base como imagem de estilo, a madeira vinho e o aro de ferro
vêm de graça, sem descrever cor nenhuma — e a silhueta fica livre.

Bônus: numa chamada só ele devolve **16 candidatos** (a 32×64), ao custo de 20
gerações. Escolher na folha de contato é mais barato que regerar.

## 2. O nível não muda se a TELA não muda

Primeira leva dos 3 níveis: todos gerados em 32×64, saíram com 43, 44 e 45px
de altura. O usuário reclamou na hora — *"ta mto igual nv1, 2 e 3"* — e estava
certo: o pro PREENCHE a tela pedida.

**A tela cresce junto com o nível:** n1 32×64 (43px), n2 32×52 (48px), n3 32×60
(60px). E a descrição muda a ESTRUTURA, não a quantidade de gosma:

| nível | altura | o que é |
|---|---|---|
| 1 | 43 | o tonel entalhado, espuma na boca |
| 2 | 48 | plataforma no meio + bica lateral jorrando |
| 3 | 60 | andaime de madeira em volta + fenda vazando |

## 3. Paleta: quantizar LOCAL, não pelo `reduce_colors`

`monta_nivel.py` depende das cores EXATAS da rampa de verde. Em vez de gastar
geração, os 3 corpos foram snapados em Python na paleta
`paletas/torre_slime_n1.png` (21 cores, 5 dos 6 verdes da rampa). Determinístico
e de graça.

## 4. Animação: mesmo pipeline da base

`animate_image` no corpo inteiro (1 geração cada) + `tools/monta_nivel.py`.
Os dois asserts passaram nos três. Emendas: 34 / 49 / 83px — a do n3 é grande,
mas em área de gosma, que muda de forma o ciclo todo.

## 5. O ataque e o Tiro1

A elite é o **LEQUE** (`tower_baseline_tuning.gd`, `elite_hits_all = true`):
acerta TODOS da janela de uma vez, anel 1, sem ponto cego. Ela **não tem cano
nem colar**:

- cano aponta pra um lado só, e a mesma cena serve torre do norte e do sul;
- colar circular desenha 360°, e o alcance real é **6 na frente e 6 atrás** —
  os lados não têm tropa (correção do usuário, 2026-09-12).

Por isso a leitura é uma BOCA transbordando, e o tiro sai dela.

`_slime_acid_fire` dispara um projétil por alvo, todos do mesmo ponto — então é
**um Area2D "Tiro1" só**, não um por projétil. Ele fica na boca:

| nível | Tiro1.position |
|---|---|
| 1 | (0, -25) |
| 2 | (0, -30) |
| 3 | (0, -42) |

## 6. As cenas de nível 2 e 3 têm root DIFERENTE

`TowerLevelArt.ensure_level` instancia a subcena e **renomeia o root pra
`Nivel<N>`**, pendurando em `torre1`. E `_vampire_marker_position` procura o
`Tiro1` como filho DIRETO de `torre1/Nivel<N>`.

Então nas cenas `_Nivel2.tscn` / `_Nivel3.tscn` o **root é o próprio nó de
nível** (`[node name="Nivel2" type="Node2D"]`, `position = Vector2(0, -16)`),
com `tile_001`, `tapete` e `Tiro1` como filhos diretos. As cenas antigas da base
embrulham tudo em `torre1/Nivel2` de novo — ali o `Tiro1` NÃO seria encontrado.

## 7. O projétil

`scenes/Projectiles/Projectile_Slime_EliteBolha.tscn` — `projectile_slime.gd`
(o mesmo dos outros quatro) + `Bolha` AnimatedSprite2D com 4 quadros recortados
de `FX/Effect and Bullet 16x16/Green Effect and Bullet 16x16.png` (células
10,7 / 11,7 / 12,7 / 11,7, vai-e-volta) + `Rastro` CPUParticles2D.

Tudo em nós na cena, editável no Inspector.

## 8. Conferido rodando

`tools/CheckEliteSlime.gd` (headless): as 3 instanciam, 14 quadros de 32×64,
`Tiro1` no lugar, e `tapete` DEPOIS de `tile_001` na árvore.
