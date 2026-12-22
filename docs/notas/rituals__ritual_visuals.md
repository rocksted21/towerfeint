# Notas de `scripts/rituals/ritual_visuals.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
ritual_visuals.gd — pedaço de ritual_system.gd (quebra de 2026-09-08): os
nós que acompanham um ritual vivo — o loop de áudio de "castando", o anel
+ barra (CastRing), a prévia da torre crescendo, e o marcador de rota.
Todos seguem o mesmo molde: um nó por time, instanciado enquanto o estado
existir, liberado quando some.
```

<a id="ritual-block-below"></a>
## `ritual_block_below`

```
De que lado da torre o bloco palavra+barra mora. A regra mora em
RitualColumn.block_below: do lado virado pro CAMPO (zona norte manda o
bloco pra baixo, zona sul pra cima) — do lado de fora não há tabuleiro pra
ele ocupar. `team` continua na assinatura: com
BADGE_TUNING.ritual_block_always_below desligado, o modo antigo (o bloco
foge do herói) volta a valer.
```

<a id="project-footprint-center"></a>
## `project_footprint_center`

```
Centro visual do bloco reservado da torre. Pra torre especial (2-3
células) o anel fica no MEIO do footprint, não grudado na célula-âncora —
era isso que deixava construção e evolução assimétricas. Cai na âncora
sozinha quando não há footprint conhecido.
```

<a id="sync-tower-grow-previews"></a>
## `sync_tower_grow_previews`

```
Prévia da torre crescendo junto com a barra do ritual: 0% escala quase
zero -> 100% escala normal durante o cast, não de repente na conclusão —
é durante esse crescimento que o mind game acontece (o rival vê o tamanho
subindo e decide se interrompe). Só cobre "tower" e "feint" com "slot"
(blefe de construção); upgrade/captura/profanação não têm arquétipo pra
crescer.
```

<a id="bloco-5"></a>
## `bloco-5`

```
process_mode DISABLED, não set_process(false): aquele só desliga o
nó RAIZ, não desce pra filho nenhum — os olhos-drone de torres
especiais continuavam escaneando e atirando na prévia como se a
torre já existisse. process_mode se propaga pra toda a subárvore.
```

<a id="route-marker-target"></a>
## `route_marker_target`

```
De qual célula o marcador deve pousar neste frame (ou {"has": false}).
- azul, fase de planejamento: QUALQUER ordem já selada com destino de
  ponto (não só "move" — capturar/profanar/upgrade/feint também). "wave"
  fica de fora (não tem célula-alvo, é uma linha de lane);
- azul/vermelho, ordem ativa: blue_active/red_active com "target".
A ordem AINDA NÃO PÚBLICA (selada, esperando a virada) só aparece pra quem
a deu — por isso o ramo de `queued_order` é do TIME LOCAL: online, quem
está olhando esta tela pode ser o cliente, que joga de vermelho.
```
