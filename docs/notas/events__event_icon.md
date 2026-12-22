# Notas de `scripts/events/event_icon.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
event_icon.gd — monta o ÍCONE do evento sorteado (2026-09-05).

Nasceu como parte do event_preview.gd, a "promessa" translúcida que ficava
plantada na célula do evento desde a abertura. O usuário cortou a promessa
("tá confuso esse evento que fica translúcido"): agora o Turno Zero mostra o
prêmio na tela e pronto — quem aparece no tabuleiro é só o evento de
verdade, quando ele nasce. Sobrou daquele arquivo o que ainda serve: a
fábrica do ícone usada pela revelação do splash.

É A CENA DE VERDADE, não um desenho parecido: instancia a mesma cena que o
evento vai usar quando nascer, com o mesmo nó de ícone ligado. Se o tile do
evento mudar no editor, a revelação muda junto, de graça. (Foi por isso
também que a ideia de um PNG por evento — o `icon_path` de TurnZeroEntry —
não foi usada: os ícones do jogo são TileMapLayer dentro das cenas, não
texturas soltas.)
```

<a id="attribute-icon-name"></a>
## `_attribute_icon_name`

```
QUAL das três células vem na próxima janela. A conta é a mesma de
MapEventSystem._spawn_attribute_event (estágio já incrementado no
agendamento, então "estágio - 1" é a janela pendente, e o módulo faz a
ordem embaralhada dar a volta) — repetida aqui, e não chamada de lá, porque
lá ela nasce junto com o evento e aqui precisa ser respondida ANTES.
```
