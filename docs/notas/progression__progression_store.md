# Notas de `scripts/progression/progression_store.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
progression_store.gd — o DISCO da metaprogressão, e só isso: contadores
crus dentro de um ConfigFile próprio (`user://progression.cfg`). Nenhuma
regra de desbloqueio mora aqui — quem decide o que está travado é o
autoload Progression (progression_manager.gd), lendo estes números contra
o ProgressionTuning.

ConfigFile PRÓPRIO em vez de um arquivo de opções compartilhado: mesmo
molde de health_bar_settings.gd (`user://health_bar_settings.cfg`) e de
lighting_manager.gd (`user://lighting_settings.cfg`) — salvar o progresso
nunca pode apagar um slider de iluminação, e vice-versa.

Separado do manager (em vez de tudo num arquivo só) porque isto aqui não
depende de Node, de cena nem de autoload nenhum: dá pra instanciar num
teste, mandar salvar num caminho de mentira e conferir o que saiu.
```

<a id="chosen-variants"></a>
## `chosen_variants`

```
Variante de torre escolhida POR HERÓI e por arquétipo:
{"orc": {"melee_base": "muralha", ...}, "vampire": {...}}. Herói ou
arquétipo sem entrada = a primeira da fila daquele arquétipo (a defensiva,
ver project_tower_variant_axis).

É a BUILD do jogador: desde 2026-09-04 a variante não é mais escolhida
dentro da partida (o flyout do dock e o "virar variante" do upgrade saíram)
— ela é decisão de PRÉ-PARTIDA, feita na seção TROPAS da janela de loadout,
e vale a partida inteira. Ver Progression.selected_variant e
scripts/ui/hero_select/tower_loadout_row.gd.

POR HERÓI desde 2026-09-04 (pedido do usuário: "quero que cada herói tenha
seu próprio loadout gravado"), igual ultimate e hino. O que continua da
CONTA é o DESBLOQUEIO: variante destrava por construir aquele arquétipo N
vezes, contado em `tower_builds`, sem separar por herói — quem escolhe é o
herói, quem conquista é o jogador.
```

<a id="legacy-variants"></a>
## `legacy_variants`

```
O formato ANTIGO de `chosen_variants`, de quando a build era uma só pra
todos os heróis: {"melee_base": "muralha"}. Só LEITURA — nunca é gravado de
volta. Serve de fallback pra quem já tinha escolhido antes de 2026-09-04:
o herói que ainda não tem entrada própria em `chosen_variants` herda esta,
e passa a ter a dele na primeira troca que o jogador fizer. Sem isto, a
mudança pra loadout-por-herói apagaria silenciosamente a build de quem já
tinha montado uma.
```

<a id="chosen-tower-aims"></a>
## `chosen_tower_aims`

```
Mira PADRÃO por arquétipo ("melee_base" -> "tank"): com que ORDEM (ver
TowerAim) a torre daquele slot nasce quando plantada — decidida na aba
TORRES do loadout (ver TowerAimLoadoutRow). De CONTA, não por herói: a
mesma regra de "TORRES não recebe hero_id" (ver
docs/notas/ui__hero_select__loadout_modal.md#open).

PERTO é AUSÊNCIA da chave, igual a `game.tower_aims` em partida — não
engorda o save com o caso mais comum. Ler/escrever passa sempre por
Progression.tower_aim_default / set_tower_aim_default; ninguém lê este
dicionário direto.
```

<a id="accept-beginners"></a>
## `accept_beginners`

```
Este jogador topa entrar em partida com quem ainda está aprendendo (a
partida roda simplificada e ele começa com menos ouro — ver
Progression.accepts_beginners). Ligado por padrão: desligado por padrão, o
novato não acharia com quem jogar.
```
