# tower_assault_call.gd + assault_trail.gd — o ATAQUE ANUNCIADO

## cabecalho

2026-09-29, pedido dele: "os ataques a torres estão muito furtivos... mesmo com o
delay e o caminho tracejado ainda está ruim de ler... quase SEMPRE eu levo o primeiro
hit do herói, só depois eu dou shield". Ideia dele: o herói FALA quando ataca (igual à
skill), com o ícone do ATAQUE do lado esquerdo do balão; e um caminho melhor que o
tracejado.

- **Balão** (`tower_assault_call.gd`): no instante em que o ataque sai (começo do
  pré-aviso, `TowerAssault.begin`, host), o herói fala uma frase curta por herói
  (`call_lines`, `call_default`) no balão da skill (`skill_callout_bubble.gd`, que
  ganhou o parâmetro `icon`), com o ícone do ATAQUE (`attack_icon`) à esquerda.
  `call_seconds` 2,4 cobre o aviso + a caminhada. Online: `NetMatch.record_assault_callout`
  → vfx "atcall" → `NetVfxReplay` chama `announcer.pop` no cliente. Vale pra IA também.
- Frases (EN no lang_en.gd, nunca mais longas): orc VAI CAIR!, vampire VOU MORDER!,
  infernal VAI QUEIMAR!, slime GOSMA NELA!, religiosos ARREPENDA-SE!, natureza RAIZ
  NELA!, reino_humano PELA COROA!, resto AO ATAQUE!. Ele vai gravar a voz depois,
  como as da skill.

<a id="caminho"></a>
## caminho

`assault_trail.gd` (HUD, tela cheia, sem toque): no lugar do tracejado fininho, as
MESMAS setinhas em arco da carta ATAQUE (`card_target_trail.gd`, agora com `tint`)
correm do herói até a torre, na cor do time de quem ataca, e cantos pulsando + véu
(`CardTargetMarks.corners`, agora estático) marcam a torre alvo.
- Setas: enquanto o herói VEM (pré-aviso + caminhada = ordem "assault" ativa).
- Cantos: do aviso até o fim da pancada (`TowerAssault.target`).
- Estado a 20 Hz; desenho por quadro só com ataque vivo (relógio de parede).
- O cliente desenha pelo retrato (ordem ativa, `asw_`/`asl_` já iam) — nada novo no retrato.
- `trail_enabled` (tower_assault_tuning) = false devolve o tracejado (`render_field`).

Backup: `../backups/casas-ataque-topo-2026-09-29/`. Não conferido rodando.
