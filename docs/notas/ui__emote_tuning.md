# Notas de `scripts/ui/emote_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
emote_tuning.gd — número do COOLDOWN COMPARTILHADO do leque de emote (ver
scripts/ui/emote_system.gd) num Resource editável pelo Inspector sem mexer
em código (regra do projeto: valor de tuning vira .tres, não const espalhado
pelo script — ver [[feedback_tunable_via_inspector]]). Instância padrão em
res://tuning/emote_tuning.tres, carregada via preload em emote_system.gd —
mesmo padrão de ComebackLaneTuning (res://tuning/comeback_lane_tuning.tres).

─── HISTÓRICO DO COOLDOWN ───
1ª: FIXO GLOBAL de 2,5s, travava o leque inteiro e só tocava som de "Erro"
    — lia como bug. Removido no mesmo dia.
2ª: GLOBAL adaptativo por "calor de spam", com véu no botão do dock EMOTE.
    O usuário gostou do véu mas pediu a trava por botão, não no dock.
3ª: um cooldown SEPARADO por emote. O usuário testou e ainda dava pra
    spammar disparando um emote atrás do outro.
4ª (esta): UM cooldown SÓ, COMPARTILHADO por todas as reações. Disparar
    qualquer emote tranca todos. O HINO fica de fora — é ordem que custa
    ouro e turno, o preço já segura o spam.
```
