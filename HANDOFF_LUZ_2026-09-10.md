# Luz da partida: escuridão e cores de time sumiram

## ✅ RESOLVIDO (2026-09-10, tarde)

**Não era valor de Inspector nem os arquivos novos de `scripts/lighting/`.**
O véu (CanvasModulate `_night` em `match_lighting_system.gd`) estava correto —
na árvore, visível, único, cor-alvo certa. O que quebrava: o fade dele usava o
`delta` do `_process`, que vem **multiplicado por `Engine.time_scale`**. A fase
de decisão / o congelamento dramático / a chegada de evento põem
`time_scale = 0`; o `delta` chega zerado, o `lerp` do véu não anda, e ele fica
**preso na cor em que estava (branco)** a partida inteira, porque um
congelamento pega antes de o fade de ~1,5 s terminar.

**Conserto:** o lerp do véu agora anda por `Time.get_ticks_msec()` (tempo de
parede), e o 1º tick assume a cor-alvo de uma vez (a noite já começa noite).
Só o véu virou tempo de parede — o resto de `tick()` continua no `delta`
escalado, que é o certo pra ele. Detalhe em
`docs/notas/lighting__match_lighting_system.md#tick`.

Reproduzido e verificado no `SmokeRun` (com `_veil_delta = 0` o mapa ficava
claro igual à print; com o conserto, noite normal).

---

## Sintoma
No jogo rodando: o mapa está CLARO (sem véu noturno) e NÃO há mais as luzes
azul (P1) / vermelha (P2) em torre, herói e núcleo. Em 09/09 isso funcionava —
há prints do estado bom.

## O que já foi feito HOJE e NÃO resolveu
Todos os valores de `scenes/lights/LightManager.tscn` foram conferidos e
restaurados para os do dia em que funcionava:

- `night_proof_lift` estava em 1.0 → voltou pra **0.0**
  (o comentário do próprio parâmetro diz que 1.0 "cancela o véu inteiro" e
  "come o azul/vermelho de time")
- `tower_energy_by_level` estava `[0,0,0]` → voltou pra **[0.4, 0.5, 0.6]**
- `hero_energy` 0 → **0.5**, `hero_radius` 30 → **80**
- `core_energy` 0 → **0.85**
- `faction_color_saturation` 0 → **0.65**
- `faction_color_strength` já estava **0.0** (correto: 0 = cor de TIME,
  azul/vermelho; 1 = cor de facção, que faz Infernal e Orc lerem igual)
- `night_darkness` está em **0.6**

O `SmokeRun` imprime `[LUZ] facção azul=infernal (1db8ff) vermelho=orc (ff2340)
forca=0.00`, ou seja **a cor calculada está certa** — mas não aparece na tela.

## Hipótese principal (não investigada)
Entre 09/09 e 10/09 entraram arquivos NOVOS em `scripts/lighting/` que ninguém
revisou nesse contexto e que podem estar sobrescrevendo os valores em tempo de
execução:

- `night_proof.gd` — aplica `modulate` em toda camada do grupo "night_proof"
- `tower_light_crowding.gd` — mexe na luz das torres
- `prop_glow.gd` — substituiu `light_prop.gd` nas velas
- `light_load_probe.gd`

**Investigar primeiro:** algum desses (ou o `match_lighting_system.tick`) está
zerando/estourando energia ou `modulate` por frame, fazendo o valor do Inspector
não valer nada. Um `print` da `light.energy` e da cor final dentro do `tick`,
com o jogo rodando, responde isso em um teste.

Segunda pista: `night_proof.register()` põe `LIGHT_MODE_UNSHADED` na camada.
Se camadas demais foram registradas (ou o CanvasModulate do véu não está no
mesmo CanvasLayer que o mundo), o véu não pinta nada — vale conferir QUEM está
no grupo "night_proof" em tempo de execução.

## Estado atual dos arquivos
- `scenes/lights/LightManager.tscn` — valores acima
- `tuning/ambient_rig_tuning.tres` — vazio = todos os defaults, `ativo = true`
  (o `AmbienteRig` são 8 luzes INVISÍVEIS criadas por código em
  `scripts/lighting/ambient_light_rig.gd`; não aparecem no editor)
- `ambient_radius_scale` está em **0.3** (estava 1.0 quando o visual era o bom)
- `candle_energy = 0.0` — as velas estão apagadas
- Iluminação nasce LIGADA (`lighting_manager.gd`, `user://lighting_settings.cfg`)

## Como testar sem abrir o jogo
```
"$GODOT" --path . res://tools/SmokeRun.tscn -- infernal orc 10 1
```
Binário: `~/Library/Application Support/Steam/steamapps/common/Godot Engine/Godot.app/Contents/MacOS/Godot`

## Armadilhas já conhecidas (não repetir)
- Textura de luz PRECISA ter alpha. `FX/light_ocluder.jpg` não tem: em blend MIX
  pinta retângulos pretos; trocar pra ADD soma brilho e desfaz o véu (jogo
  chapado). Solução usada: PNG com gradiente radial e alpha 0 na borda.
- O tabuleiro não começa em (0,0): `game.ORIGIN` é (16,-16) e é o CENTRO da
  célula (0,0). O campo vai de y −32 a 224 (meio = 96, não 128).
