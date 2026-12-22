# Notas de `scripts/net/net_troop_buffer.gd`

<a id="cabecalho"></a>
## `cabecalho` (2026-09-23)

Jitter buffer das tropas no CLIENTE. Substitui a versão de 2026-09-22 que
morava em `net_match.gd` (`_shift_net_targets` + `interp_delay_ms`).

**Queixa que isto ataca:** "no cliente está travando, parece que o FPS está
baixo mas não está". FPS alto com movimento aos solavancos = a tela desenha
liso, quem engasga é o DADO das tropas.

**O furo da versão anterior:** as estampas de tempo eram a hora LOCAL em que o
retrato era aplicado, e cada tropa só guardava DOIS pontos (de onde, pra onde).
Num Wi-Fi de celular os pacotes chegam em rajada (o rádio dorme e entrega 2-3
de uma vez), e o WebSocket (TCP) segura tudo atrás de um pacote perdido. Então:

1. retrato atrasa → o desenho passa do fim do trecho → a tropa PARA;
2. a rajada chega → só o último pacote vira trecho, com span = tempo da parada
   → `alpha` já entra em ~0,45 → a tropa PULA quase metade do caminho.

Parar + pular a cada engasgo é exatamente "parece FPS baixo". Além disso o
atraso usado (`interp_delay_intervals = 1.0` no .tres) era um retrato só, sem
folga nenhuma.

**Como é agora:**

- o HOST carimba cada retrato com `hms` (`Time.get_ticks_msec()` dele, em
  `net_match._stream_once`);
- o CLIENTE guarda, por tropa, uma trilha de amostras `[hms, x, wide_offset,
  charge_row, route_row]` — UMA POR PACOTE aplicado, inclusive os da rajada
  (`note_packet` roda em `_on_snapshot_received`, não no quadro);
- o desenho anda no relógio do host, atrasado (`advance`), e interpola entre
  as duas amostras que cercam o instante (`apply`). Como a hora é a da
  MONTAGEM, a chegada irregular some: a rajada só enche a trilha.
- sem amostra depois do instante (a rede secou de verdade, além do atraso) a
  tropa para no último ponto, igual antes — sem extrapolação.

Host de build antiga (sem `hms`) cai na hora da chegada: fica igual ao
comportamento antigo, só que com todas as amostras da rajada.

<a id="pico"></a>
## `pico` — quanto atraso usar

Referência: o pacote que chegou MAIS RÁPIDO nos últimos
`interp_offset_window_ms` (desvio mínimo chegada − hms). Cada pacote mede:

- `late_ms` = quanto ele chegou depois dessa referência;
- `gap` = intervalo de host desde o anterior.

Pra nunca faltar amostra, o atraso tem que cobrir `gap + late_ms` do pior
pacote. `_need_peak` guarda esse pior caso e esquece devagar
(`interp_peak_decay_ms_per_second`). Atraso alvo = pico + `interp_margin_ms`,
preso em `interp_delay_min_ms`..`interp_delay_max_ms`.

`gap` acima de 3x o nominal (~200ms a 15/s) não entra no pico: é engasgo
que nenhum atraso razoável cobre. Era 1,6x na 1ª versão — curto demais: os
buracos de 100-200ms do host ficavam de fora e o buffer secava neles. A
janela de decisão (6/s = 166ms) agora conta; lá nada anda, e o pico esquece
sozinho depois.

<a id="note-packet"></a>
## `note_packet`

Chamado a cada retrato APLICADO (depois de `apply_packet`), com o
`_client_latest_troops` já reconstruído — então cada amostra tem a posição
completa da tropa naquele retrato, mesmo que o delta só tenha trazido um campo.
Trilha de tropa que sumiu do retrato é apagada ali mesmo.

<a id="advance"></a>
## `advance`

`_behind` = desvio de referência + atraso. Ele DESLIZA até o alvo a
`interp_delay_slew` (10% = o relógio de desenho anda a 0,9x ou 1,1x por um
tempo), porque pular o atraso faria a tropa andar pra trás ou saltar. Só pula
seco se a diferença passar de `interp_resync_ms` (começo de partida,
reconexão).

**Medir no HUD do cliente** (`debug_hud_net`):
`NET buffer intervalo= chegada=+ atraso=atual/alvo aplicar=`

- `chegada=+` alto e oscilando = a linha engasga (Wi-Fi, 4G);
- `atraso` colado no teto (300) = subir `interp_delay_max_ms` ou olhar o
  `rtt=` no HUD do host;
- `aplicar=` = pior custo recente (ms) de aplicar um retrato no quadro. Se
  passar de ~8 ms num celular, o engasgo é CPU no quadro do retrato, não rede.

Não testado em duas máquinas.

## `fileira-livre` — descida, volta e caverna suavizadas (2026-09-30)

Medido com a bancada `tools/NetDuo.tscn` (duas instâncias na fila ranqueada):
na volta da skill o corpo do herói no cliente subia em DEGRAUS de ~2 px a
cada 3-5 quadros, e na descida do ULTIMATE dava passos de 12 px (host: 6 px
lisos). Causa: o buffer só suavizava `x`/`wide_offset`/`charge_row`/
`route_row`; `lane` chegava CRUA a cada retrato (15/s) e ainda ADIANTADA
~110 ms em relação ao `x` desenhado na hora atrasada. Enquanto a tropa
desce do platô (`intro` walking_in/reviving), entra na caverna
(`outro` entering_cave) ou o herói volta pra casa (`hero_skill_returning`),
`lane` é fileira absoluta que anda — é aí que o degrau aparece.

Conserto: a amostra guarda também a FILEIRA DE DESENHO da tropa crua
(`row_fn` = `game._troop_visual_row`, ligado em `net_match.setup`) e se ela
está livre. Se qualquer ponta está livre, a fileira interpolada vai pra
`troop["_net_row"]`, que `match_geometry._troop_visual_row` lê antes de
tudo. Interpolar a fileira de DESENHO (e não `lane`) atravessa a troca de
estado sem pulo: na ponta que já saiu da descida a fileira é
`lane + wide_offset * span`, na outra é `lane` — o valor é contínuo.
Fora desses estados `_net_row` é apagada e nada muda pra tropa comum.
`_net_row` só existe no dicionário local do cliente; o host nunca escreve.
