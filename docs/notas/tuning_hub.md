# Notas de `scripts/tuning_hub.gd` / `TuningHub.tscn`

<a id="cabecalho"></a>
## `cabecalho`

```
Criado em 2026-09-09, pedido do usuário: "já estamos ficando com muitos .tres
e eu to me perdendo". Eram 49 painéis espalhados por tuning/, achados só por
memória ou grep.

COMO USA: abre TuningHub.tscn, clica no nó TuningHub. O Inspector mostra os
49 .tres em 8 grupos dobráveis. A setinha de cada linha expande os campos do
recurso ali mesmo — é o MESMO recurso do arquivo, então Ctrl+S grava o .tres
de verdade. A cena não guarda valor nenhum (todo export tem o preload como
default), então salvar a cena nunca "congela" uma cópia dos números.

NÃO É AUTOLOAD e não entra em cena de partida. Nenhum sistema lê tuning pelo
hub: cada um continua com o próprio preload do .tres que usa. Se o hub sumir
amanhã, o jogo roda igual — ele é índice, não infraestrutura. É por isso que
ele pode listar tudo sem criar dependência entre sistemas que não se conhecem.

MANUTENÇÃO: .tres novo em tuning/ = uma linha nova no grupo certo. O parser
avisa se o class_name não existir, e o teste de carga é
`--headless --script` instanciando a cena e conferindo que nenhum export
voltou null (foi assim que os painéis foram validados).
```

<a id="grupos"></a>
## `os 8 grupos`

```
1. Regras da partida — economia, progressão, as duas fases do turno, turno
   zero, comeback, rede.
2. Combate (tropa e torre) — o painel de dano, a escada de nível, entrada de
   tropa, cadência de golpe, cargas de interromper, IA de interromper, rastro.
3. Herói — corpo, movimento, plaquinha, hino, ultimate, emote.
4. Evento e leilão — palco, agarrar, pagamento em moedas, cartaz da virada,
   coluna do ritual.
5. Interface e telas — botões de ação, foco da zona de construção, mira por
   toque, pular revelação, selo e ícone de torre, cena de interromper, portão
   e morte do núcleo.
6. Habilidades e projéteis — as especiais dos quatro heróis e os projéteis.
7. Cenário e visual da tropa — arena e aparência da tropa.
8. Partículas e desempenho — liga/desliga geral, qualidade adaptativa e
   quantidade configurável dos emissores CPU/GPU por cena.

A ordem é a de quem procura: "quanto custa" antes de "quanto machuca" antes
de "como aparece". Grupo não é pasta — os arquivos continuam todos soltos em
tuning/.
```

<a id="luz"></a>
## `o que ficou de fora`

```
ILUMINAÇÃO NÃO ENTROU (2026-09-09): ambient_rig_tuning.tres,
relight_tuning.tres, scenes/lights/biome_palette.tres e os 6 presets de
scenes/lights/presets/. O LightManager estava sendo mexido em paralelo e o
hub não podia fixar preloads em caminhos que ainda iam mudar. Quando a
iluminação assentar, é um grupo "8. Luz" e mais 8 linhas — nada mais.

tilesets/*.tres e themes/*.tres também ficaram de fora, mas por outro motivo:
não são painéis de tuning, são dado gerado por script (ver
project_cursed_tileset e os irmãos) ou tema de UI. Mexer neles no Inspector é
o caminho errado.
```
