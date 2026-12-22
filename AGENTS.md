# Arcane Feint — regras permanentes de performance

## Regra principal

Não fazer otimização por suposição. Antes de alterar lanes, movimento,
targeting, animações ou efeitos, medir uma partida real, principalmente no
turno 5+ quando o vampiro entra no alcance.

## O que não repetir

- Não chamar funções mutáveis ou caras, como aplicação de locks/correções de
  faixa, dentro de consultas puras usadas por loops de distância, targeting ou
  combate.
- Não recalcular o mesmo par tropa-inimigo, grid ou capacidade várias vezes no
  mesmo frame quando um cache por frame resolver o caso.
- Não culpar automaticamente as duas lanes, animações de run/attack ou
  partículas sem comparar o custo real de CPU e GPU.
- Não usar contagem de `draw` sozinha como diagnóstico. Sempre comparar
  `proc`, `phys`, profiler da partida, `draw`, `obj`, `node`, `res` e `tex`.
- Não deixar prints de debug verbosos ou profiler ligados no jogo normal.
  Instrumentação deve ser opt-in e não pode virar a correção do problema.
- Não desativar globalmente efeitos, TileMaps ou animações só para esconder uma
  queda de FPS sem um teste A/B e confirmação de que aquele sistema é a causa.

## Procedimento quando o FPS cair

1. Reproduzir no cenário real e registrar o primeiro frame/turno ruim.
2. Usar o `[RenderSpike]` e o profiler para identificar o bloco dominante.
3. Alterar uma causa por vez, preservando o comportamento visual e de combate.
4. Rodar validação do Godot e repetir o mesmo cenário antes de manter a mudança.

