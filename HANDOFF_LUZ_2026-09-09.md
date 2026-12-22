# Luz — o que foi feito, o que ficou aberto (2026-09-09)

## 1. RESOLVIDO — borda reta / retângulo da luz de ambiente
O `ambiente.tres` carregava o `ext_resource` do PNG mas **não tinha a linha
`texture =`**, então caía no padrão do script: `FX/light_ocluder.jpg`, que é JPG
e não tem alpha. Em blend MIX quem desenha a borda é o **alpha**
(`cor = mix(cor, textura.rgb, textura.a)`); alpha 1 no quadrado inteiro = o
retângulo inteiro repintado. Em ADD o mesmo JPG funciona (canto preto soma
zero) — por isso só o ambiente mostrava borda.

**Conserto:** `FX/light_falloff_soft.png` (novo) — smoothstep 256x256 com a
MESMA curva no rgb e no alpha. O alpha morrendo na borda mata o retângulo; o
rgb caindo junto guarda a vinheta. `scenes/lights/presets/ambiente.tres` aponta
pra ele. Nenhum tuning mudou.
Nota: `docs/notas/lighting__light_prop_preset.md#textura-alpha`

## 2. RESOLVIDO — retângulo pálido perto do núcleo
Não era tile e não era "coisa perto da luz". O renderizador 2D do Godot aceita
**16 luzes por ITEM desenhado**; passando disso ele larga luz fora sem avisar.
O item de um TileMapLayer é o QUADRANTE de render (padrão 16 tiles = 256px), e
o quadrante da metade azul via **20** luzes. A largada era a de AMBIENTE (MIX),
e sem ela aquele retângulo desenhava o terreno cru — pálido. Apagar as velas
"consertava" só porque tirava luz da conta.

**Conserto:** `quadrante_de_render = 4` (64px) em `terrain_arena_tuning.gd`,
aplicado por `TerrainArena._limita_luz_por_item()` em toda cópia de terreno.

Medido (bancada, `modo=contar`) — pior caso de luzes num mesmo item:

    quadrante   rig de ambiente (8 luzes)   rig pela metade (4)
    256px               20 (estoura)                16
    128px               16 (no limite)              12
     64px               12                           8

⚠️ Depois que você acrescentou 2 velas e subiu o raio delas de 28 pra 46, a
medição voltou a **15 em 64px** — está a UMA luz do teto. Toda torre nova come
mais uma vaga.
Nota: `docs/notas/rendering__terrain_arena.md#quadrante-de-render`

## 3. RESOLVIDO — velas
- `chao_infernal`: 2 das 8 caíam FORA do campo (local x=16 → mundo −48) e 4
  estavam sem bioma (verdes num chão de lava). Ficaram 6, bioma INFERNAL.
- `chao_vampire`: não tinha vela de verdade — o nó `Velas` estava
  `visible = false` com uma vela marcada `category = AMBIENTE`. Ficaram 6,
  bioma VAMPIRE, categoria PROP.
- A faixa em que uma vela aparece (local x 64..240, ou 240..416 quando o nó pai
  tem offset) está em `docs/notas/rendering__terrain_arena.md#velas-sao-adorno`.

## 4. RESOLVIDO — placa e halos imunes ao escuro
Módulo novo `scripts/lighting/night_proof.gd`. São DOIS escuros:
1. o Véu Noturno é um CanvasModulate (multiplica o canvas inteiro) — não dá pra
   escapar sem trocar de CanvasLayer, o que quebraria a câmera. Saída:
   compensar, pondo o `modulate` da camada como o INVERSO da cor do véu;
2. as luzes 2D repintam — a de ambiente é MIX e SUBSTITUI. Saída: material
   unshaded.

Ligados hoje: as duas `HeroNameplateLayer` (ouro + cargas, via
`scripts/hero_layer.gd`) e a `BuildZoneRelightLayer` (halos azuis/brancos, via
`match_bootstrap.gd`). A placa tem shader próprio, então nela o unshaded entrou
como `render_mode unshaded;` em `shaders/hero_nameplate.gdshader`.
Conferido na tela nos dois casos.
Nota: `docs/notas/lighting__night_proof.md`

---

# ABERTO — a vela acende fraco demais

## O que está provado (diferença de QUADRO INTEIRO, sem conta de coordenada)
Com a vela `vela_undead3` em mundo (152,9), texture `light_ocluder.jpg`,
texture_scale 0.409, blend ADD:

| luz | energy | cor | pegada na tela |
|---|---|---|---|
| a vela | 2.22 (0.85 do preset × `prop_energy_scale` 3.0) | (1, 0.45, 0.2) | quase nada — 8.7k pixels, pico 1.08 |
| luz de teste no MESMO ponto, mesma textura e escala | 4.0 | branca | disco branco enorme — 52k pixels, pico 2.53 |

A conta de energia+cor explica só ~3,3× de diferença. A pegada real é MUITO
maior que isso. **Então falta uma causa.**

## Diferença estrutural entre as duas (o suspeito nº 1)
A luz de teste foi pendurada direto em `mapa1`. A da vela é neta de
`AdornoBlue` (`AdornoBlue/Adornos_fixos/velas/vela_undead3/PropLight`), e
`AdornoBlue` tem `z_index = -1` (o chão tem −2). Vale conferir, nesta ordem:
1. pendurar a MESMA luz da vela direto em `mapa1` e ver se ela acende — se sim,
   é o z_index/hierarquia do adorno;
2. `range_z_min` / `range_z_max` e `range_item_cull_mask` da luz da vela;
3. o teto de 16 luzes por item (o item embaixo da vela pode estar cheio) —
   `modo=contar` já dá o número.

## Duas armadilhas de MEDIÇÃO que custaram rodadas (não repetir)
1. `get_viewport().size` já vem em pixel FÍSICO (2940x1780), enquanto
   `get_global_transform_with_canvas()` está no espaço de projeto (960x540). A
   conversão certa é `img.get_width() / 960`, e o fator MUDA de execução pra
   execução. Errar isso põe a sonda em cima de outra coisa e o teste responde
   bonito a pergunta errada — aconteceu duas vezes.
2. `LightProp._process` reacende a luz TODO quadro: apagar o `PropLight` sem
   `prop.set_process(false)` antes não vale nada.

## Correção do que eu disse antes
O número "o ambiente MIX come metade da vela (contraste 0.945 → 0.455)" e o
"energy 83 não muda nada" saíram da sonda no lugar errado. **Ignore os dois.**
O que vale é a tabela de pegada acima.

---

# BANCADA — `res://tools/LightShot.tscn`
    "$GODOT" --path . res://tools/LightShot.tscn -- tag=x modo=y herois=infernal,orc

modos: (vazio) duas fotos · `diag`/`diag2`/`diag3` fotografam o mesmo quadro
congelado tirando um suspeito por vez · `bisect` (brilho médio) e `degrau`
(quina — é o que acha quem desenha uma borda) · `fatos` números crus ·
`censo` toda luz com posição/tamanho/blend · `contar` luzes por item, por
tamanho de quadrante · `quadrante` fotos com 16/8/4/2 · `vela`/`teto`/`sozinha`/
`nova` os testes da vela.

# Também em aberto (de antes)
Torre/núcleo/tropa são **ADD** e ADD SOMA: com muita torre acesa o mapa clareia.
O ambiente (MIX) não soma — 8 luzes ou 2 dão quase a mesma imagem, então cortar
`colunas_por_lado` de 2 pra 1 em `tuning/ambient_rig_tuning.tres` devolve 4
vagas de luz em TODO item do mapa, de graça. É o corte mais barato que existe
hoje, e ainda não foi feito.
