# Notas de `scripts/HadoukenCharge.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Efeito de "carga de energia" (estilo Hadouken do Ryu), em CPUParticles2D
(compatível com renderer mobile/celular).
As partículas NASCEM num círculo ao redor do centro e são puxadas PARA
DENTRO (radial_accel negativo — nunca de dentro para fora). Conforme o
tempo de carga passa, esse círculo de nascimento fica mais LARGO (o raio
em torno do centro aumenta) e mais camadas de partículas entram em ação —
a escala de cada partícula não muda.

CPUParticles2D não tem "amount_ratio" (isso é exclusivo de GPUParticles2D),
então o aumento de partículas ao longo do tempo é feito ligando camadas
(layers) progressivamente, em vez de mudar o "amount" de uma só (o que
reiniciaria o pool e causaria um pisca feio).
```

<a id="set-progress"></a>
## `set_progress`

```
Pra tocar sincronizado com um progresso externo (ex.: a barra do ritual de
upgrade, ver RitualSystem._sync_tower_upgrade_charge_team) em vez do timer
interno — chame set_process(false) na instância antes de usar isto, senão
o _process daqui por cima ainda tenta avançar _charge_t sozinho e briga
com o valor externo. Nunca desliga uma camada já ligada (mesmo
comportamento de _apply_progress): progresso é sempre crescente aqui.
```
