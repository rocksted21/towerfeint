# Notas de `scripts/heroes/hero_ultimate_gift.gd`

## `cabecalho`

ULT GRÁTIS DO NÍVEL 4 (2026-10-01). Pedido dele, em cima da ideia "nv4 dá 1 ULT de presente"
do handoff `HANDOFF_2026-10-01_XP_DO_HEROI.md`: "pode implementar o ult do lvl 4 ... pra fechar
logo o jogo.. dai o botao fica aceso e sem o contador de manas, e talvez a palavra GRATIS no
lugar da mana? ... faca do melhor jeito".

Regra:
- Chegou no nível `free_ult_level` (4) → ganha `free_ults` (1) ULTIMATE sem mana. Os dois
  números moram em `tuning/hero_xp_tuning.tres`, grupo "O que o nível faz". `free_ults = 0`
  desliga tudo.
- Com o XP só por viradas (regra ativa) os dois heróis chegam no nv4 juntos (virada 16) e os
  dois ganham o presente — é um acelerador de fim de partida, não vantagem de um lado.
- O presente NÃO substitui as outras travas do ULT: fase de combate, herói já na lane, atacando
  torre, DEFESA travada etc. continuam valendo (`HeroUltimateSystem.is_ready`). Só a mana sai.
- Com o presente na mão, o ULT gasta o presente e a mana fica intacta (mesmo com a barra cheia).
- Gastou, o próximo volta a custar `ultimate_cost` (5).
- Sem preço em mana (`ultimate_cost` 0 ou mana desligada) não há o que perdoar: nada muda e
  a carta segue mostrando o de sempre.

Quem pergunta e cobra é o `HeroUltimateSystem`: `free_now(team)` (usado por `mana_ok`, pela
carta e pela IA) e `_begin` (gasta o presente em vez da mana).

Na tela:
- Carta do ULTIMATE: GRÁTIS (sem acento, a fonte pixel não tem Á) no lugar dos pips, na cor
  `ultimate_free_color` do `card_hand_tuning.tres` (verde da paleta-mestra, "estado bom").
  Acesa quando o resto das travas deixa; sem mana não treme o painel.
- LEVEL UP do nv4: uma linha a mais, "ULT GRATIS!" (`free_ult_text`), na mesma cor, embaixo da
  linha da skill.

IA: com o presente na mão ela solta o ULT assim que há `AI_ULTIMATE_MIN_ENEMY_BODIES` inimigos
na lane — de graça não se guarda.

Online: o host conta os gastos (`ulf_b`/`ulf_r` no retrato); o que sobra sai do nível, que o
cliente já sabe pelo `beat`. Não é segredo (a plateia vê igual). Não testado em 2 aparelhos.

Backup antes da mudança: `../backups/ult-gratis-e-previa-golpe-2026-10-01/`.
