# Eco de Guerra — ataque do holograma

O Eco usa uma cópia temporária da tropa, fora de `game.troops`. O mesmo
dicionário alimenta o corpo em `EcoGuerraGhost` e os disparos, com
`home_band` e `wide_offset` na faixa de destino e `visual_nodes` apontando
para o corpo holográfico. Alvos, caches, movimentos e estados pendentes da
fonte não são reaproveitados. Os buffs têm uma cópia própria e a flag
`variant_eco_guerra` fica desligada para impedir ecos recursivos.

Após 1 segundo de apresentação, o Eco escolhe um inimigo vivo da outra
faixa dentro do alcance da tropa. A conjuração e o quadro de impacto
respeitam o tempo da unidade. A fonte morta antes da apresentação/disparo
não inicia outro ataque. A fonte conserva seus contadores e seu gesto.

O antigo resolvedor aplicava dano direto e queimadura após um atraso,
sem lançar projétil ou habilidade. Desde 2026-10-03, os ataques usam os
mesmos módulos das tropas reais:

- Golem: Pedregulho ou Onda Gama conforme o contador da fonte.
- Beholder: feixe ou Explosão Ocular.
- Lich: conjuração, tornados ou pilar de fogo, com Pira no nível apropriado.
- Líder Religioso: Decreto/Consagração pelo módulo de habilidades.
- Demais atiradores: projétil por nível, impacto e efeitos associados,
  incluindo a Ninhada do Slime Chefe.

O dano rolado da cópia recebe `variant_echo_damage_mult` no final
(0,55 no catálogo), incluindo bônus aditivos. Queimaduras e outros status conservam os valores
das habilidades. O holograma tem prazo de morte e não participa de
marcha, pareamento, seleção de alvo normal nem respawn.

O Pedregulho captura o dicionário do atacante no pouso. Isso permite um
atacante temporário sem índice na lista e mantém a identidade do atacante
real quando a lista muda durante o voo. O corpo holográfico volta ao idle
quando termina o clipe de ataque; o Lich permanece durante a sua leva de
lançamentos.

O evento de rede `wecho` transmite só a receita visual. O cliente não
aplica dano nem dispara habilidades a partir desse evento; os disparos
e efeitos seguem os eventos dos módulos de ataque. A bancada
`tests/eco_guerra_runtime_probe.tscn` usa a partida real e isola o ataque
do Eco para verificar projéteis, dano, origem e encerramento.
