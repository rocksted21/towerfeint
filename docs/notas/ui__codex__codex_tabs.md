# Notas de `scripts/ui/codex/codex_tabs.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
codex_tabs.gd — o CONTEÚDO de cada aba do codex. Uma função por eixo, cada
uma devolvendo a lista de cartões (ver MetaCard) daquela aba.

Separado de codex_screen.gd porque a tela cuida de moldura, cabeçalho,
abas e rolagem — coisa de layout — e isto aqui cuida de PERGUNTAR ao
autoload Progression o que está travado e traduzir a resposta em cartão.
São dois assuntos com motivos diferentes pra mudar: a tela muda quando o
visual muda, isto muda quando entra conteúdo novo no jogo.
```

<a id="towers"></a>
## `towers`

```
─────────────────────────── TORRES ───────────────────────────
Todas as variantes de todos os arquétipos, agrupadas por arquétipo. Aqui a
lista é COMPLETA (as travadas depois da próxima também aparecem): o codex é
justamente o lugar de ver o mapa inteiro do que dá pra conquistar — o
seção TORRES do LOADOUT é que mostra só a próxima (ver
Progression.variant_loadout_entries), pra não virar uma coluna alta demais.
```

<a id="emotes"></a>
## `emotes`

```
────────────────────────── PROVOCAÇÕES ──────────────────────────
Aqui o cartão não é só leitura: tocar num emote liberado EQUIPA ou
desequipa (ver Progression.set_equipped_emotes). O leque da partida cabe
poucos botões na altura da tela, então o jogador escolhe aqui quais leva.

`on_changed` é o callback que manda a tela redesenhar a aba — mais simples
que sincronizar cartão por cartão, e a aba é pequena.
```

<a id="events"></a>
## `events`

```
─────────────────────────── EVENTOS ───────────────────────────
O EIXO TRAVADO POR INTEIRO (2026-09-03). Diferente dos outros três, aqui
não se destrava item por item: ou o sorteio da abertura existe pra este
jogador, ou não existe nenhum (ver Progression.events_unlocked e
TurnZeroSystem._events_allowed).

Travado, cada face vira um "???" com a MESMA meta — de propósito. É o que
transforma o corte em teaser: o jogador conta três coisas escondidas ali e
sabe exatamente o que fazer pra abrir, em vez de simplesmente nunca
desconfiar que o sistema existe.
```
