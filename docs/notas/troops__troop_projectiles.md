# Notas de `scripts/troops/troop_projectiles.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
troop_projectiles.gd — projétil de cada tropa à DISTÂNCIA, editável
direto no Inspector (2026-08-21, pedido do usuário: "quero escolher
pelo editor a cena do projétil"). Autoload TroopProjectiles (ver
project.godot) via TroopProjectiles.tscn — instancia UMA vez pro jogo
inteiro, é só um Node sem visual, nunca aparece na tela.

Pra trocar o projétil de uma tropa: abre TroopProjectiles.tscn no
editor, seleciona o nó TroopProjectiles, arrasta a cena desejada (ver
scenes/Projectiles/) pro campo do tipo certo no Inspector, salva a
cena. Nada de código muda.

Tipo sem campo preenchido aqui cai no fallback de sempre (ver
troop_system.gd/_troop_projectile_scene): primeiro o script de
comportamento da tropa (scripts/troops/<tipo>_behavior.gd), depois o
cajado do Beholder.

Os nomes dos campos abaixo são exatamente as chaves de TROOP_TYPES
(ver scripts/data/troop_registry.gd) — só entram aqui os tipos
"ranged" (à distância); melee não atira projétil.
```
