# Economia da IA: +MANA, +OURO e minas (2026-10-02)

## Responsabilidade

`scripts/rituals/hero_ai/hero_ai_economy.gd` oferece candidatos para o mesmo diretor que
avalia construção militar, skills, ULT, defesa e ataque. Não inicia ações nem cria outro
orçamento. O diretor executa as APIs normais e chama `note` depois de uma ação aceita.

`board.own_towers` contém apenas torres militares. Minas ficam em `own_mines`,
`slots.mina` e `lane.mines`; não completam o objetivo militar do herói, não defendem
uma lane e não contam como fonte de reforços do Zarak.

## +MANA

- Respeita `HeroHomeTask.can_start`: herói livre em casa, uma torre pronta, mana
  incompleta e custo de ouro, se configurado.
- Ganha preferência na abertura depois da primeira torre, com pouca mana. A pontuação
  cai quando já há ouro para a próxima melhoria militar, mana alta ou pressão recente.
- Recusa meditar sob ataque, perigo no campo, torre muito ferida sendo pressionada ou
  uma oportunidade de punição do rival.
- Prevê o prazo real do próprio cast, inclusive término antecipado quando a mana enche.
  Para cada torre própria alcançável, soma o tempo do rival para juntar mana pública e
  o prazo de defesa do ataque. Se o armamento da defesa já fecharia durante a meditação,
  com a margem `exposure_timing_margin_seconds`, adia o cast.
- A previsão usa `HeroMana.public_value("blue")`; não lê a mana real mascarada por uma
  DEFESA secreta. Um rival meditando só pode atacar depois de ser liberado.

## +OURO

Minerar custa a mana configurada, rende o ouro configurado após o prazo e mantém a
regeneração normal. A IA usa quando o ouro ajuda a pagar a próxima torre ou melhoria,
especialmente se os +10 fecham a diferença. Guarda ao menos `mine_task_keep_mana` e
eleva essa reserva para o custo do ESCUDO quando há pressão ou o rival já tem mana
pública para ATACAR.

`home_task_wait` mantém o cast comum para ele não se cancelar a cada pensada. Libera a
mineração se surgir ataque às torres, perigo, uma corrida real pelo núcleo ou um ataque
rentável ao rival exposto. `HeroAiDirector.order_started` cancela a tarefa no mesmo comando depois de a nova
ação ser aceita, antes do próximo pagamento; sem ação possível, continua minerando. A
meditação presa continua até o jogo liberá-la.

## Mina de ouro

- Exige o mínimo configurado de torres militares prontas. O limite é uma mina inicial
  após esse mínimo e depois uma mina por `mine_ai_towers_per_mine` militares, sem contar
  minas como defesa.
- Recusa investimento nas posturas DEFENDER/CORRIDA, sob ataque ou com perigo/pressão
  altos. Uma lane ameaçada sem torre militar não recebe a mina no lugar da defesa.
- Usa o posicionamento seguro do builder. Evoluções pedem a API normal de upgrade,
  mina saudável, fora de pressão e ouro suficiente para o preço mais a reserva.
- Consulta o limite real de viradas em `combat_phase_tuning`. Restantes = limite menos
  a virada atual. Só investe quando a renda adicional recupera o preço com
  `mine_profit_margin_turns` de margem. Quando o limite por virada está desligado,
  usa um horizonte conservador de oito pagamentos.
- O benefício de uma evolução é a diferença de renda entre os níveis, não a renda total.

## Variação e tuning

Ganância e espaçamento são sorteados uma vez por partida. A disputa final também passa
pelo ruído pequeno já existente no diretor. Não há sorteio novo a cada pensada que
possa impedir uma decisão urgente.

| Chave em `hero_ai_tuning` | Padrão | Regra |
| --- | --- | --- |
| `home_task_spacing_seconds` | 14 | Intervalo entre inícios de casts em casa |
| `home_task_max_danger` | 0,4 | Perigo máximo para começar cast comum |
| `meditate_max_pressure` | 1,1 | Pressão recente máxima para meditar |
| `mine_task_keep_mana` | 1 | Reserva mínima após pagar +OURO |
| `mine_invest_spacing_seconds` | 12 | Intervalo entre investimentos em minas |
| `mine_max_danger` | 0,3 | Perigo máximo para investir |
| `mine_profit_margin_turns` | 1 | Pagamento extra exigido além do retorno do custo |

Integração compilada em cópia isolada: 12 scripts, 0 erros de GDScript.
Sem partida ou testes de gameplay; ver registro na nota geral da IA.
