# Notas de `scripts/troops/religious_leader.gd`

Líder Religioso (`lider_religioso`, tropa especial dos Religiosos): duas skills
alternadas, como as outras especiais. Tuning em `tuning/religious_leader_tuning.tres`.

<a id="skills"></a>
## Decreto e Consagração

- **Decreto**: faixa de luz que atravessa a lane inteira; cada inimigo leva um
  único impacto. O projétil é a cruz `FX/religiosos/cruz_decreto.png` (48×96,
  em pé na arte, girada 90° no voo, topo na frente) sobre o rastro laranja. Depois dele a próxima ação é Consagração.
- **Consagração**: a bênção voa até um Monge/Padre aliado da mesma lane, dentro
  de `consecration_range_grids`. O projétil é a cruz
  `FX/religiosos/cruz_consagracao.png` (28×28) voando em arco. Só vale quando CHEGA; o aliado fica com halo
  dourado e o próximo golpe dele sai `consecrated_strike_mult`x (uma vez só).
  O Padre consagrado dispara tiro fortalecido (visual `empowered`).
- Sem aliado elegível, o Líder usa Decreto (continua útil sozinho).

<a id="pressao"></a>
## Pressão (1x1): ataque acima de buff

Se há inimigo a `attack_pressure_grids` dele na lane, o Líder usa Decreto mesmo
com aliado para abençoar. A checagem roda ao começar a conjuração E ao soltá-la
(inimigo que chega durante o cast troca a bênção por Decreto e libera a reserva
do aliado). Mede na grade do combate (`TroopReach._combat_distance`), não na
posição visual, que tem deslocamento de formação. Nunca por quadro.

<a id="visual-e-online"></a>
## Visual e online

Simulação só no host. FX são eventos `religious_skill_fx` replicados
(`cast_*`, `decree`, `blessing`, `blessed`, `empowered`, `impact`); o halo
vem de `religious_consecrated` no snapshot e some quando o golpe é gasto
(`false` explícito, porque o cliente mescla campos). Bancada:
`tools/ReligiousSkillsCheck.tscn`.

<a id="arte-nova"></a>
## Arte nova do Líder (2026-09-30) — PENDENTE

O Líder N1 antigo (32 px, corpo 17×29) foi reprovado: pequeno e sem definição
ao lado do Gorlas. Regra da escada, igual ao `Demon.tscn`: **mesmo corpo e mesmo
quadro 48×48 nos 3 níveis**; o nível cresce no que vai em volta (roupa, arma,
cor), nunca no tamanho.

- **Versão Jesus (fazendo agora)**: PixelLab character
  `6aa8d392-322d-455b-8068-d9dfdf1ba956` (v3, 48). É o N1: túnica branca,
  faixa vermelha, cruz de madeira. N2 = manto vermelho nos ombros, auréola,
  coroa de espinhos, cruz maior. N3 = glorioso: bordas douradas, manto longo,
  auréola grande, cruz dourada com pedra de luz. Gerados como personagens
  NOVOS por texto (v3, 2 gerações cada; `create_character_state` custa 20-40):
  N2 `95f3d8ce-…`, N3 `01ffcb15-…` (REPROVADOS: iguais entre si).
  **Escada atual (a separar por cor + cabeça + mão, como o Demon)**:
  N1 peregrino marrom, cajado sem cruz `f2c89249-91ea-4e41-9753-126ab443c645`;
  N2 = o B acima (`6aa8d392-…`); N3 ressuscitado branco/dourado, auréola de
  raios, estandarte `3a6e87ea-…` (48, ficou pequeno ao lado do Demon N3);
  refeito em 56×56: `e4670faa-cbb3-4640-b968-477071f71af7` (corpo 44×54).
- **Versão A (FAZER DEPOIS)**: PixelLab character
  `bddb7535-1b19-4f3f-8472-24dbcb7b4ebe` (v3, 48, corpo 42×46). Capuz
  vermelho, túnica roxa com ouro, barba, cajado com cruz dourada. Ele gostou,
  mas é rico demais pra N1: **o A é o N3**. Descer tirando peças: N2 = capa
  vermelha, cruz de madeira maior, pouco ouro só na borda; N1 = túnica marrom
  simples, sem capa e sem ouro, cajado de madeira com cruzinha. Mesmo rosto.

**Instalado 2026-10-01** (ele: "faz assim mesmo, baixa e põe no jogo"): folhas
`Lider1/2/3_*` em `tilesets/enemys/Religiosos_4_chars/Lider/pixellab_lider/`
(célula 60/64/90, pé 15 px abaixo do centro), cena regerada por
`tools/monta_tropas_religiosos.py` com `leader(nivel)` e `foot = 45`.
Parado (respiração, 4 quadros) e andar (tranco CraftPix 0,3,1, 6 quadros, 3
direções) desenhados por código em `work/jesus-niveis-2026-09-30/`
(`andar.py`, `andar_lado.py`, `frente.py` = medidas, `cru.py` = quadros crus).
Ataque = PixelLab v3 cru, 8 quadros: N1/N2 terminam com o cajado/cruz deitado
e não voltam à pose; N1 de lado ajoelha; N3 de frente é o melhor (estouro de
luz). Backup do Líder antigo: `../backups/lider-antes-jesus-2026-10-01/`.
