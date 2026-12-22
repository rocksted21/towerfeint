# hero_ai_exposure.gd — punir o +MANA enquanto há tempo

## Pedido e decisão — 2026-10-02

O jogador meditando tem as torres expostas. A IA deve aproveitar o começo
do cast, mas um ataque emitido tarde dá tempo para o herói sair e defender.
O módulo mede essa janela usando os mesmos destinos, caminho e linha do
tempo usados pelo ataque real. Não fixa “6 segundos desde o começo”.

## Prazo de ataque e de defesa

`estimate(cell, attacker)` reaproveita `TowerAssault._vertical_stand`, o
fallback permitido pelo tuning e `game._manhattan_path`. O tempo calculado é:

`impacto = warn_seconds + passos × HERO_STEP_TIME + Charge.timeline.impact_at`

Com a configuração atual são 1,5 s de aviso, 0,113 s por célula e 6 s de
carga. O cálculo do caminho reserva um passo inteiro para cada célula; não
tenta antecipar a fase do relógio de movimento. `exposure_timing_margin_seconds`
acrescenta 0,35 s para a quantização dos passos e a disputa do último clique.

`TowerGuard.can_guard` aceita o comando até `impacto - guard_click_cutoff`.
Esse cutoff é 1,5 s. O dash não se soma ao prazo: quem clicou em tempo arma
a defesa e o próprio sistema agenda a saída para a pancada. Portanto a
meditação precisa cobrir o último instante do clique, mesmo que o impacto
ocorra um pouco depois do fim do cast. O caso sem DEFESA EM PESSOA usa o
impacto como prazo conservador. O caso sem ataque carregado usa o primeiro
frame de contato de `HeroSwingClock`.

Exemplo com 10 passos: impacto previsto em 8,63 s; último clique em 7,13 s.
A janela segura pede mais de 7,48 s de meditação restante. Quando o cast
está no sexto ou no sétimo segundo já não há bônus de exposição.

## Mana cheia antecipa o fim

O prazo visível `HeroHomeTask.seconds_left` é limitado pelo tempo previsto
para encher a mana com a regeneração da meditação. A consulta usa
`HeroMana.public_value(team)`, que conserva o saldo mostrado ao rival quando
DEFENDER tem pagamento escondido. Não usa `value`, `has`, `pips`, defesa
armada, alvo da guarda ou `_concealed_mana` do adversário.

O saldo mostrado pode ser maior que o saldo real quando há um pagamento
oculto: nesse caso a janela estimada fica menor, nunca maior. A IA pode
deixar passar uma oportunidade, mas não recebe informação secreta.

## API e guardas

- `_init(game)` recebe a partida.
- `window_seconds(team = "blue")` retorna a janela do cast, ou zero se o
  tuning permite defender durante ele.
- `estimate(cell, attacker = "red")` retorna destino, tempo de caminhada,
  tempo até o impacto e prazo de clique. `{}` significa alvo/destino ilegal.
- `attack_value(cell, board = null)` retorna zero para um ataque normal e
  um bônus positivo para uma oportunidade que cabe na janela pública.
- `expiring(cell, horizon = 0.5)` diz se a oportunidade expira antes da
  próxima pensada indicada.

O bônus exige mana própria suficiente, ataque habilitado, herói livre,
torre atingível e sem escudo visível. Mantém as travas de skill/ULT, ataque
em curso, DEFESA própria e atordoamento. A arbitragem de sobrevivência,
reserva de mana e postura continua no diretor.

Tuning em `HeroAiTuning`: `exposure_attack_bonus = 70.0` e
`exposure_timing_margin_seconds = 0.35`. Nomes foram enviados ao integrador;
o módulo não altera os recursos nem cria um atalho fora da arbitragem.

## Custo e limite da verificação

Consulta executada na pensada da IA, sem nó, `_process`, simulação paralela
ou varredura de tropas. Cada alvo usa as consultas existentes de destino e
um caminho de tamanho limitado pelo tabuleiro. As consultas de footprint
existentes são responsabilidade de `RitualTargeting`; não há busca par a
par de tropas ou novos cálculos de combate.

Código e chamadas foram conferidos por leitura. Não houve execução do jogo,
teste de partida, benchmark em celular nem teste online em dois aparelhos.

Integração compilada em cópia isolada: 12 scripts, 0 erros de GDScript.
Ver registro na nota geral da IA.
