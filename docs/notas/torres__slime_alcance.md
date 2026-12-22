# Torre_Slime_Alcance (ALCANCE) — os 3 níveis (2026-09-13)

Segunda torre feita pelo caminho da seção 14 do `GAMEDESIGN_torres.md`.
A receita de lá valeu inteira; aqui ficam só as diferenças desta torre.

## 1. O ataque manda na forma

`alcance_ring_near = 3`, `alcance_ring_far = 4` — ela é **cega no 1 e no 2**.
Por isso pernas longas e **vão grande embaixo**: o buraco do alcance é o buraco
do desenho.

E `_slime_catapult_fire` dispara **duas** bolas por ciclo, de **dois marcadores
diferentes** (`Tiro1` e `Tiro2`, o segundo agendado na metade do `shot_cooldown`).
Daí os **dois braços** — torre de alcance de um braço só mentiria sobre a
cadência.

Mira o grupo de **mais HP** no alcance, não o mais perto, e a bola **ESMAGA**:
dano em área no ponto de queda (`radius` 1.2/1.6/2.0 grids) + hit stop. O
`_spawn_goo_zone` que ela chama é só o estouro visual — a catapulta não gruda
mais ninguém.

## 2. Caixa 64×64, não 32×64

`TOWER_FOOTPRINTS["alcance"] = Vector2i(2, 2)`. Os PNG são **64×64** (regra da
seção 13: o PNG tem o tamanho da CAIXA), com a arte encaixada no pé e
`position = Vector2(0, -16.5)` nos dois nós — o mesmo chão da base e da elite.

| nível | altura da arte | % da caixa |
|---|---|---|
| 1 | 49 | 77% |
| 2 | 52 | 81% |
| 3 | 56 | 88% |

A escada é curta porque o n1 já nasceu alto — é o arquétipo mais alto dos
quatro, e a margem de 4px da seção 5 trava o n3 em 56.

## 3. A tela teve que ficar mais ESTREITA, não só mais alta

Primeira leva do n2 em 62×56 devolveu **49px, a mesma altura do n1** (16 de 16
candidatos entre 48 e 49). Alargar a tela junto não adianta: o `pro` mantém a
proporção do que ele entende como o objeto.

O que resolveu foi **estreitar**: 54×58 devolveu de 49 a 58px, e o candidato
escolhido tem 52. Regra prática pro próximo nível: mexer na **razão** da tela,
não no tamanho dela.

<a id="ataque"></a>
## 4. A animação é de ATAQUE, e o braço é desenhado por CÓDIGO

Duas versões foram jogadas fora antes desta:

1. **Loop de idle com o braço balançando.** Errado no conceito — a torre atira a
   cada 1,8s e a folha rodava solta a cada 2s, então o arremesso nunca caía no
   tiro. E o balde nunca esvaziava: balançava cheio pra sempre.
2. **`animate_image` com o tronco congelado e a faixa dos braços livre.** O
   modelo **apagou os braços** nos quadros do meio e jogou a gosma como pontos
   soltos. Repetido com dois prompts, mesmo resultado: ele não segura uma peça
   rígida e comprida.

**O que ficou:** `tools/monta_braco.py` desenha o braço, sem IA nenhuma.

- a **haste** é uma linha de 2px do pivô (onde o braço encontra o tronco) até o
  balde;
- o **balde** é um recorte da própria arte aprovada, transladado pelo arco —
  não rotacionado, pra não esfarelar;
- o corpo (tronco + pernas + tudo entre `meio[0]` e `meio[1]`) é copiado
  intacto em todo quadro.

Girar o BITMAP do braço inteiro também foi tentado e descolava a haste do
tronco no fim do arco — a linha desenhada garante que ele nunca desgruda.

Duas animações no MESMO `AnimatedSprite2D`, no mesmo `SpriteFrames`:

| animação | quadros | loop | velocidade | o que é |
|---|---|---|---|---|
| `default` | 4 | sim | 4.0 | parada, balanço de ±3° |
| `attack` | 10 | **não** | 14.0 | desce -28° (impulso), sobe a +42°, e o balde volta **vazio** |

A bola sai no quadro 6, que é onde o balde esvazia.

### O gancho

`SlimeTower._play_catapult_arm(cell)`, chamado no começo de
`_slime_catapult_fire` **e** de `_slime_catapult_second_shot` (uma rajada são
dois arremessos). Ele toca `attack` e reconecta `animation_finished` pra voltar
em `default`.

Ela **não** usa `core._play_tower_shooter_attack`: aquele caminho espera um
corpo de atirador separado (`TOWER_SHOOTER_PAIRS`, um `Node2D` com um
`AnimatedSprite2D` filho) e animações por direção `attack_<dir>_lvl<N>`. Aqui a
torre inteira é um sprite só e o arremesso é simétrico — registrar um par com o
nome `Tiro1` pegaria a torre ELITE junto, que também tem um nó com esse nome.

`sprite.frame = 0` depois do `play()` é obrigatório: o segundo tiro da rajada
chega com a animação já tocando, e `play()` continuaria de onde estava, pulando
o impulso.

## 5. Cor: o `style_image` NÃO segurou a madeira

Com a elite como imagem de estilo, os 16 candidatos vieram **marrons**
(vermelho-vivo 32-40%, luz 39-50 contra 73 da base). A correção foi a do passo
14.4, em Python: mapear cada pixel por **luminância** na rampa de madeira da
base — só as cores com saturação > 0.22 mais os pretos de contorno, jogando
fora os cinzas neutros, que é onde o mapeamento por distância RGB caía (e
derrubava o vermelho pra 12-18%).

## 6. Os marcadores

Medidos pelo **centroide dos pixels de gosma na faixa dos braços** (só acima do
corte — no n3 a gosma respingada no andaime puxava o centro pra baixo e
desalinhava o `Tiro1`).

| nível | Tiro1 | Tiro2 |
|---|---|---|
| 1 | (-24.7, -30.0) | (23.6, -30.2) |
| 2 | (-24.9, -33.0) | (23.8, -33.2) |
| 3 | (-20.6, -33.6) | (20.0, -34.0) |

## 7. O projétil

`scenes/Projectiles/Projectile_Slime_AlcanceBola.tscn` — `projectile_slime.gd`
+ `Bola` AnimatedSprite2D com 4 quadros de
`FX/Effect and Bullet 16x16/Green Effect and Bullet 16x16.png` (linha 9,
colunas 19-22: a esfera sombreada) + `Rastro` CPUParticles2D. Sem `scale`
reduzida e com `impact_scale` 1.3 — é pedra de catapulta, tem que chegar
pesada.

## 8. Conferido rodando

`tools/CheckAlcanceSlime.gd` (headless): as 3 instanciam, 16 quadros de 64×64,
`Tiro1` **e** `Tiro2` no lugar, `tapete` depois de `tile_001`, e só o corpo
recebe material depois de `TowerOutline.apply`.
