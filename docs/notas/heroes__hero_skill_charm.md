# Notas de `scripts/heroes/hero_skill_charm.gd`

<a id="cabecalho"></a>
## `cabecalho`

ENCANTO da Velara (2026-09-27, aprovado: "vampiro gostei pode fazer").

- Toque: alvo = a inimiga MAIS FORTE (mais vida agora; empate = a mais perto do meu núcleo).
  Fora: herói, torre marchando, já encantada, tropa entrando/saindo, zona protegida do spawn.
- Ela desce na faixa do alvo mirando ONDE ELE VAI ESTAR (`_lead_x`): sem isso passava da tropa
  e conjurava de costas (1º teste). Depois anda até `charm_reach_cells` na frente dele.
- Chegou: a tropa vira do time dela até morrer ou alcançar o núcleo. Solta par de briga e travas
  que apontavam pra ela; a direção da marcha e o lado do sprite saem do time, então ela vira
  sozinha. Velara conjura `charm_cast_seconds` (pose de golpe) e volta pra base.
- **Encantada pode pontuar no núcleo**: o encanto termina quando ela alcança o núcleo, ou quando
  morre/sai do campo. A recarga da skill começa depois que o efeito termina.
- Alvo morreu no caminho: troca pela mais forte da mesma faixa; nenhuma ou passou de
  `charm_approach_max_seconds`: ela volta.
- Rede: `team`, `charm_from` viajam na tropa; o alvo vai como `charm_target_id`
  na tropa-herói. Não testado em 2 máquinas.

<a id="visual"></a>
## Visual (`hero_charm_marks.gd`, provisório Kenney)

Indo: FIO rosa da Velara até o alvo + MIRA girando nele (`magic_03`). Encantada: ANEL no chão
por baixo do corpo (`circle_03`) + CORAÇÃO flutuando na cabeça (`symbol_01`), somem no último 1 s.
Tudo em `hero_skill_tuning.tres` (texturas, cor, tamanhos) pra trocar pela arte do PixelLab.
Falta arte: pose de conjurar da Velara (hoje é o golpe).

## `progressao` — 2026-10-01

Encanto respeita nível/lane na escolha inicial e na troca de alvo. Nv1/2/3
pegam comuns até esse nível; nv4 inclui a especial. Controle continua até
morte/núcleo e a recarga começa no fim do efeito, como antes.

## `trava-grid` — 2026-10-02

O alvo precisa avançar 3 grids desde seu lado de nascimento em direção ao centro.
`charm_min_advance_cells` no tuning regula essa margem. Para COLS=13: Velara
vermelha só aceita azuis em x>=3; Velara azul só aceita vermelhas em x<=9.
O espelho usa COLS-1, preservando a mesma distância dos dois lados.

- A carta/botão só acende se houver inimiga elegível fora da zona protegida.
  Essa prévia usa o nível atual e todas as lanes, sem herdar a seleção anterior.
- A escolha na lane, a troca de alvo durante a caminhada e a chegada revalidam
  a mesma regra. Uma tropa que recua para o spawn perde a elegibilidade.
- A IA compara HP apenas entre inimigas permitidas; uma nv3 no spawn não esconde
  uma inimiga menor que já avançou. O host também valida pedidos online.
- O texto da skill mostra a distância mínima em português e inglês.

O vínculo/corrente que soltaria a tropa ao iniciar outra ação segue como proposta;
esta mudança aplica somente a trava espacial. A encantada ainda pode pontuar e
continua sob controle até morrer ou alcançar o núcleo.

Validação: `tests/velara_charm_grid_test.tscn`, Godot 4.7.2 headless, 35
verificações passaram (spawn dos dois lados, limite, nível/lane atuais, mana,
retarget/chegada e política da IA). Ainda sem partida manual ou teste online
em duas máquinas. As traduções novas passaram os critérios de tamanho e
placeholders; o checker completo mantém um aviso anterior de outro texto.
