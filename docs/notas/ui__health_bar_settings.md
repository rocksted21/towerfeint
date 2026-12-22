# Notas de `scripts/ui/health_bar_settings.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
health_bar_settings.gd — autoload (ver project.godot [autoload]).

Preferência do jogador pra barra de vida das TROPAS (não torre/herói/
núcleo). Pedido do usuário 2026-09-01: com muita tropa nv1/nv2 na tela as
barrinhas viravam poluição visual — "eu sabia que ia acontecer isso, mas eu
precisava pra testar dano". Então:
  - Nível 3 (tropa cheia) e slot "especial" (qualquer nível): SEMPRE mostra
    — poucas na tela, e é a informação que mais importa.
  - Nível 1 e nível 2 comuns: cada um tem seu próprio toggle nas opções,
    desligado por padrão.
Quem lê isto é match_renderer.gd (_draw_all_troop_health_bars).

Mesmo molde de lighting_manager.gd: ConfigFile PRÓPRIO (não mistura com
volume nem com iluminação) pra salvar um slider não apagar o outro.
```
