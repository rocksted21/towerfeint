# Notas de `scripts/progression/progression_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
progression_tuning.gd — TODOS os números da metaprogressão num Resource
editável no Inspector (tuning/progression_tuning.tres). Nenhuma meta de
desbloqueio é `const` em código de propósito: apertar/afrouxar a curva é
ajuste de gosto, e ajuste de gosto se faz no Inspector, não pedindo aqui
(mesmo molde de comeback_lane_tuning.gd e troop_visual_tuning.gd).

Quem lê isto é o autoload Progression (ver scripts/progression/
progression_manager.gd e scenes/progression/ProgressionManager.tscn, que
é uma CENA justamente pra este .tres aparecer no Inspector).

Os quatro eixos têm MOEDAS DIFERENTES, decisão do usuário 2026-09-02:
  variantes de torre -> USO daquele arquétipo (construir/evoluir)
  2º ultimate        -> VITÓRIAS com aquele herói
  variante de hino    -> VITÓRIAS com aquele herói (mesma moeda do ultimate)
  provocações        -> NÍVEL DE CONTA (XP de partida)
```

<a id="bloco-2"></a>
## `bloco-2`

```
───────────────────────── VARIANTES DE TORRE ─────────────────────────
Quantas variantes de cada arquétipo já nascem liberadas. A ordem é a do
dicionário TowerStats.TOWER_VARIANTS[slot]. O catálogo atual é: MURALHA,
PÓLVORA, ARÍETE e GÊMEOS; GUME, SOMBRA, DOBRA-BRIGA e ROUBA-POSTO
(ASSASSINA removida em 2026-09-24); CERTEIRO, COBERTURA, VIGIA CRUZADO e RICOCHETE; FORTALEZA,
AVANÇO, ECO DE GUERRA e FALANGE (que era do melee_base até 2026-09-18,
quando trocou de slot com o PORTALANTE, removido). Subir este número libera mais de cara;
baixar pra 1 deixa apenas a primeira variante disponível.
```

<a id="count-upgrades-as-builds"></a>
## `count_upgrades_as_builds`

```
Evoluir uma torre conta como construção pro contador acima. Ligado porque
o pedido foi "construir/evoluir aquela torre N vezes" — e porque só
construir tornaria o eixo ESPECIAL (torre cara, pouco construída) lento
demais em relação ao PORRADA.
```

<a id="show-upcoming-ultimate-slot"></a>
## `show_upcoming_ultimate_slot`

```
Mostrar um slot travado de "próximo ultimate" no seletor mesmo quando o
herói ainda não tem uma 2ª receita escrita (ver HeroUltimates.LOADOUT).
Ligado por padrão: o usuário vai escrever os ultimates novos depois, e até
lá o slot serve de promessa com meta legível — mesma regra que ele
escolheu pras variantes travadas ("aparece só a próxima, nome oculto,
meta legível"). Desligue quando todos os heróis tiverem as duas receitas.
```

<a id="anthem-unlock-wins"></a>
## `anthem_unlock_wins`

```
───────────────────────────────── HINOS ─────────────────────────────────
Vitórias COM AQUELE HERÓI que cada variante travada do hino custa — mesma
moeda do ultimate (ver ultimate_unlock_wins acima), curva PRÓPRIA porque um
hino é só apresentação e pode destravar num ritmo diferente. Índice 0 = a
2ª variante (a 1ª, "hino padrão", é sempre livre), índice 1 = a 3ª, etc.
Herói com mais variantes do que entradas aqui repete a última (ver
wins_for_extra_anthem).
```

<a id="xp-per-level"></a>
## `xp_per_level`

```
Custo em XP de CADA nível, a partir do nível 1. Índice 0 = do nível 1 pro
2, índice 1 = do 2 pro 3... Acabando a tabela, todo nível seguinte custa
`xp_per_level_after_table`. Curva rasa de propósito no começo: os dois
primeiros emotes novos saem em 2-3 partidas, o resto vai esticando.
```

<a id="emote-unlock-levels"></a>
## `emote_unlock_levels`

```
───────────────────────────── PROVOCAÇÕES ─────────────────────────────
Nível de conta que libera cada emote, por id (ver EmoteCatalog.EMOTES).
Emote que não aparecer aqui é tratado como liberado desde o nível 1 — a
tabela só precisa listar o que é desbloqueável.
```

<a id="bloco-8"></a>
## `bloco-8`

```
Quantos emotes cabem no leque da partida. O leque é uma coluna colada no
dock direito (ver EmoteSystem._open_flyout): com a lista inteira ele
passaria da altura da tela, então o jogador EQUIPA os favoritos no codex e
leva só estes pra partida. Mexer aqui muda a altura do leque.
```

<a id="bloco-9"></a>
## `bloco-9`

```
─────────────────────── EVENTO DA RUN (TURNO ZERO) ───────────────────────
O caça-níquel da abertura (ver TurnZeroSystem) é a QUARTA coisa que um
jogador novo tem que aprender ao mesmo tempo — junto de virada, cancelar e
variante de torre. Decisão do usuário 2026-09-03, depois de dar um tutorial
ao vivo pra um amigo: o evento sai do onboarding, porque é o único dos
quatro que NÃO é o laço central do jogo. Até destravar, a run começa direto
(splash de herói, sem sorteio e sem evento nenhum no mapa) e o codex mostra
o eixo inteiro como "???" com a meta legível — a mesma linguagem que as
variantes travadas já usam.

DUAS PORTAS, e destrava por QUALQUER UMA das duas:
  vitórias — a porta principal. 1 = "sua primeira vitória", que faz o
             sorteio virar recompensa em vez de parede de nível.
  nível    — a saída de emergência de quem joga bastante e não vence: sem
             ela, quem só perde nunca veria o evento existir.
Zero em qualquer uma das duas desliga aquela porta; zerar as DUAS libera o
evento pra todo mundo desde a primeira partida (é como o jogo era antes).
```

<a id="bloco-10"></a>
## `bloco-10`

```
HANDICAP DO VETERANO. Quanto ouro a MENOS o jogador experiente começa numa
sala com um novato (2026-09-03, pedido do usuário: "crie uma dificuldade pro
player mais antigo"). Só vale na sala MISTA — dois veteranos ou dois novatos
começam iguais.

Referência pra mexer aqui: a partida começa com 40 (EconomyTuning.
starting_gold) e a renda é 20 por virada. Então esta vantagem é um bônus/
desconto por cima disso — 15 já é quase uma torre base (20) de folga. É o
parafuso mais sensível desta feature — se o
amigo do usuário ganhar fácil demais, é este número que sobe; se o veterano
ficar sem jogo, desce. Começou em 30 e o usuário baixou pra 15 antes do
primeiro teste — 15 deixa o veterano com 20 e atrasa a primeira torre em
duas viradas, sem deixá-lo parado olhando.
```

<a id="crystals-per-win"></a>
## `crystals_per_win` / `crystals_per_loss`

```
Cristais por partida (2026-09-19, pedido do usuário pro alpha: "+100 vitória /
+50 derrota, número no .tres"). Empate paga como derrota. Entra em
Progression.record_match_end junto com o XP, e a tela de fim mostra "+N" com
o ícone de cristal ao lado do "+XP" (ProgressionResultPanel).

É temporário: a loja de SKINS vai ser por dinheiro real (ver a memória
project_janela_skins_loja). Quando o IAP entrar, zerar os dois aqui — nada
mais depende deles.
```
