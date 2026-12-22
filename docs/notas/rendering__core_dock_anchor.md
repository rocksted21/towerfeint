# Notas de `scripts/rendering/core_dock_anchor.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
core_dock_anchor.gd — o núcleo mora no VÃO DA DOCK, e o vão é TELA.

─── O BUG (relato do usuário 2026-09-07, dois prints: faixa aberta ao norte
e ao sul) ─────────────────────────────────────────────────────────────────
"ao mudar o zoom da câmera quando ocorre a lane adicional, o núcleo que fica
no meio fica fora de esquadro."

Ele está certo, e a causa é conceitual, não numérica. Desde 2026-09-06 o
núcleo deixou de ser peça de tabuleiro e virou peça de DOCK: ele foi morar
na janela entre Frame_Top e Frame_Bottom (ver MatchHUD.tscn e o comentário
de CORE_POS_BLUE em arcane_feint_match.gd). Só que ele continuou guardado
como coordenada de MUNDO — um par de números que só cai dentro daquela
janela enquanto a câmera estiver no lugar exato em que ele foi medido
(x=176, y=CAMERA_Y_BOTH_LANES, zoom CAMERA_ZOOM_CLASSIC).

A faixa de virada quebra justamente essas duas hipóteses ao mesmo tempo: o
zoom cai pra ComebackLaneTuning.opened_camera_zoom e o centro sobe ou desce
meia faixa (ComebackLaneSystem._begin_reframe). O vão da dock não se mexe —
é UI —, então o núcleo escorrega pra fora dele e desalinha com a moldura.

─── A CORREÇÃO ────────────────────────────────────────────────────────────
Parar de guardar mundo e passar a guardar TELA. CORE_POS_BLUE/RED continuam
sendo a fonte única — mas agora como CALIBRAGEM: a gente projeta o const uma
vez pela câmera de REPOUSO DE REFERÊNCIA (a mesma em que ele foi medido) pra
descobrir em que pixel de tela o usuário quis o núcleo, e reprojeta esse
pixel de volta pro mundo usando a câmera de repouso ATUAL. Em partida sem
faixa a conta é identidade — o núcleo não anda um pixel — e com a faixa
aberta ele acompanha o vão.

─── POR QUE `camera_base_*` E NÃO `world_camera` ──────────────────────────
Porque o núcleo é ALVO: o hitbox da arte é a linha de chegada da tropa (ver
core_hitbox.gd). A câmera de VERDADE ainda sofre os zooms dramáticos e
transitórios (evento no mapa, relíquia, ultimate — MatchUI.
_update_event_dim_and_zoom, hero_ultimate_stage), e amarrar o alvo nela
faria a tropa perseguir um núcleo fugindo durante a encenação. O REPOUSO
(camera_base_position/zoom) só muda quando a faixa abre — que é exatamente,
e só, o caso que este arquivo existe pra resolver.
```
