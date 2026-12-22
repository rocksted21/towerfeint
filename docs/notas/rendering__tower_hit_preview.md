# Notas de `scripts/rendering/tower_hit_preview.gd` e `tower_hit_skulls.gd`

## `cabecalho`

O GOLPE NA BARRA (2026-10-01). Pedido dele: "o atk a torre dependendo do lvl do heroi esta
obscuro a respeito do dano que sera causado... qnd o heroi estiver carregando o golpe, vamos
colocar na propria barra de torre o tanto que o golpe vai tirar... com uma coloracao diferente
na propria barra, piscando... e caso vai matar a torre colocar umas caveirinhas simbolizando que
vai destruir ... tudo pra ficar intuitivo no celular".

Como lê:
- Só enquanto o herói rival está CARREGANDO a pancada (ataque carregado, do lado da torre, antes
  do contato) — `TowerAssault.charging_on`. No pré-aviso e na caminhada não aparece (ele pediu
  "quando o herói estiver carregando").
- O pedaço é a MESMA conta do dano de verdade: `TowerAssault._damage` (ATAQUE × nível do herói,
  `attack_mult_by_level`) ÷ `TowerHealth.level_life` (vida por nível da torre). Subiu de nível
  no meio da carga, o pedaço cresce na hora.
- O pedaço pisca entre `hit_preview_color` (amarelo-fogo da paleta, lê em cima do azul e do
  vermelho) e o trilho vazio — "isto vai sumir" — com um corte escuro onde a vida vai parar.
- Derruba = o enchimento inteiro pisca e aparecem as caveirinhas (`#caveiras`).
- Escudo visível na torre cancela a previsão para ambos. DEFENDER armado/correndo/de guarda
  cancela apenas para o dono: o atacante continua vendo o pisca e as caveiras até o golpe,
  sem revelar a decisão secreta pela interface.
- Relógio de parede no pisca: pausa dramática não congela o aviso.

Números no `tower_assault_tuning.tres`, grupo "Prévia do golpe (10-01)";
`hit_preview_enabled` false desliga tudo.

Custo: a barra já redesenha a 20 Hz (UiRefresh); a conta é por torre e só olha o registro do
ataque do rival (um herói por time). Nada de varredura de tropa.

Online: tudo sai do retrato que já existia (ataque `asl_*` com o relógio da carga, vida `t_hp`,
escudo `t_sh`, defesa `tga_*`/`tg_*`, nível pelo `beat`/XP). A previsão não exige campos novos; o saldo aparente da mana usa `mana_hidden_b/r`
(ver `match__hero_mana.md#defender-secreto-2026-10-01`).

## `caveiras`

Camada própria (`tower_hit_skulls.gd`, z 4 = a dos selos de torre): a camada da barra (z 1)
fica EMBAIXO da arte da torre (pedido 10-01: tropa passando cobre a barra) e a caveira em cima
da barra cairia atrás da arte. Fileira de `hit_preview_skulls` (3) caveiras 7×7 com contorno,
centrada logo acima da barra, cada uma pulando (`hit_preview_skull_bob`) com fase própria; os
olhos acendem em `hit_preview_eye_color` junto com o pisca da barra. Desenhadas por código
(textura 9×9 feita uma vez) — a fonte pixel não tem glifo de caveira. Tamanho do pixel em
`hit_preview_skull_px` (1 = 9 px de mundo, 18 na tela). Torre de obra com a barra do ROMPER
por cima: sem caveira (ficaria em cima da barra do ROMPER).
