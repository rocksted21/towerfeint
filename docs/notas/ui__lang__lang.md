# Notas de `scripts/ui/lang/lang.gd`

<a id="cabecalho"></a>
## `cabecalho`

Versão em INGLÊS do jogo (pedido do usuário 2026-09-24): botão IDIOMA nas
Opções e a regra de ouro "o texto em inglês NUNCA passa do número de
caracteres do português" — o layout inteiro foi medido no PT, então com o
inglês igual ou menor nada estoura.

Como funciona:
- O código e as cenas continuam em português. Nada foi traduzido "na fonte".
- `lang_en.gd` é um dicionário PT -> EN. `Lang._apply` monta um `Translation`
  (lang_translation.gd) e registra no `TranslationServer`.
- Todo `Label`, `Button`, `RichTextLabel`, placeholder e tooltip do Godot já
  se traduz sozinho (auto_translate_mode herdado da raiz = ALWAYS). Por isso
  quase nenhuma tela precisou de mudança.
- O que o Godot NÃO traduz sozinho é texto desenhado à mão (`draw_string`,
  glifo a glifo). Esses pontos chamam `Lang.t(texto)`:
  NameplateText.measure/draw, PixelWordFont.measure_width/layout,
  world_alert_overlay (avisos flutuantes, LEVEL UP, fala da caverna),
  render_reveal (placa da ação), render_orders (_draw_action_word e
  _draw_world_tag), render_heroes (provocação do herói), cancel_scene,
  ult_chest_reveal/_banner, coach_chrome.wrap_lines (traduz a frase ANTES de
  picar em palavras), verb_bar (frase + palavra MENTIR antes do bbcode) e
  comeback_lane_modal (a frase inteira "Faixa nova ao SUL.", porque "SOUTH"
  sozinho não caberia no lugar de "SUL").
- Em português o `Translation` é REMOVIDO do servidor (não só trocado o
  locale): o Godot cai no locale de fallback "en" quando não acha a chave, e
  com ela registrada o jogo sairia em inglês mesmo com PT escolhido.

Texto que ainda sair em português no inglês = chave faltando em lang_en.gd.
Acrescentar a linha (texto EXATO do código, com %d/%s no lugar do número) e
rodar `python3 tools/lang/check_lang.py`.

<a id="boot"></a>
## `boot`

Sem escolha salva em `user://lang.cfg`, segue a língua do aparelho:
português -> PT, qualquer outra -> EN. Quem joga no celular em inglês já abre
o jogo em inglês sem precisar achar o botão IDIOMA escrito em português.
Chamado no `_ready` do autoload DisplaySettings, antes da primeira tela.
