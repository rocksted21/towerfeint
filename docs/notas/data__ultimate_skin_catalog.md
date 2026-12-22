# Notas de `scripts/data/ultimate_skin_catalog.gd`

Texto completo dos comentários que o `.gd` só aponta (`## ver ...#ancora`).

<a id="cabecalho"></a>
## `cabecalho`

```
Skins de ultimate por golpe (índice). SKINS vazio = só a padrão em todos.
```

<a id="liberados"></a>
## `FREE_UNLOCK`

2026-09-21, pedido do usuário: *"libera pra mim os ultimates todos como se eu
tivesse comprado"*. Com a chave ligada, os itens (MAESTRO, ATIRADOR,
SAQUE) aparecem COMPRADOS na janela SKINS e podem ser equipados sem
gastar cristal.

O **preço continua escrito** em cada entrada: no dia em que a loja for valer
de verdade, é `false` aqui e nada mais. Quem lê é `ProgressionCosmetics.owned`
(e não só a fachada `Progression`), porque equipar passa por lá.

Foi junto com a saída dos quatro botões de obra das Opções: com os itens
liberados, o caminho de teste é equipar pela própria loja.


## `textos` — frases de BUILDS reescritas (2026-09-26)

Texto ditado pelo usuário: o GUERREIRO diz que pontua (5 no núcleo) e o
ATIRADOR diz que NÃO pontua — a troca já existia (`HeroGunnerTuning.
scores_on_core = false`), só não estava escrita. ATIRADOR subiu pra 2º. As
quatro listas por herói viraram uma só (`ENTRIES`).
