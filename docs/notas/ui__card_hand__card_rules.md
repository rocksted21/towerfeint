# card_rules.gd — quando cada carta acende

## cabecalho

Espelho das condições dos botões antigos, sem regra nova:
- ATAQUE: herói livre (sem ataque em curso, sem stun), alguma torre do rival que
  `tower_assault.can_target` aceita e que ele ainda não está batendo, e mana.
- DEFESA: torre sua que o rival está vindo bater/batendo (`engaged`), de pé e sem
  escudo, e mana. É a carta que salta quando o rival ataca.
- ROMPER: mesmas condições do INTERROMPER em cima da obra (`interrupt_on_site.gd`).
  `show` (a barra na obra, ver romper_bar.md) = o rival tem obra de torre/evolução —
  com ou sem mana, com ou sem fase (09-29: "mesmo que não tenha mana"). `obra()` é
  a pergunta única, usada também pela barra.
- SKILL: `hero_skill_button.usable()`; o número é a recarga.
- ULTIMATE: a conta do botão antigo (`match_ui_dock._update_hero_skill_button`).
  Gasto, sai da mão; o baú da ultimate devolve o uso e a carta volta.

`short_mana` = só falta mana: o toque na carta apagada treme o painel de mana.
