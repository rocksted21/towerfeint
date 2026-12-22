# Notas de `scripts/troops/orc_hunter_charge_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
orc_hunter_charge_tuning.gd — tuning da investida visual do Caçador Orc
antes de arremessar a lança (ver troop_visuals.gd/_hunter_charge_phase e
_hunter_charge_offset), num Resource editável pelo Inspector (regra do
projeto: valor de ajuste vira .tres, não const espalhada pelo script).
Instância padrão em res://tuning/orc_hunter_charge_tuning.tres.

Pedido original 2026-09-03: "ele recuar pra pegar impulso e então correr
e atirar" — reaproveita a animação run_attack_*_lvl* que o usuário
desenhou (solta o golpe no 6º frame, contra o 4º da "attack" parada).
Refeito 2026-09-04 depois da queixa "esse movimento antes de atacar não
está muito bom": tirou o recuo pra trás (só avança agora), e a volta
deixou de arrastar o corpo enquanto run_attack ainda tocava a passada de
AVANÇO (lia como moonwalk) — ver ts._hunter_is_recovering, que troca a
animação pra "walk" só na volta. Puro TEATRO: desloca o nó visual, nunca
troop.x — o grid/combate/alcance continuam exatamente como sempre. 3
trechos ao longo da janela até o frame de impacto (TROOP_ATTACK_IMPACT_
FRAMES) e depois dele: avança (acelerando, pico no instante do
arremesso), trava um instante nesse pico (sinaliza que a lança saiu), e
só então volta andando pro lugar de origem.
```
