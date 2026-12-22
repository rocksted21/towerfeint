# Notas de `scripts/troops/troop_hit_stop.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
O HIT STOP, criado em 2026-09-11 a pedido do usuário: "vamos fazer a torre de
alcance mostrar que ela é realmente forte... todo inimigo atingido por ela vai
receber hit stop, com animação de hurt dele".

NÃO É TIME STOP — o usuário corrigiu isso na mesma conversa, em cima da hora:
"nao time stop! eh hit stop.. nao eh pra parar o jogo.. eh pra parar so o
enemy atingido". Nada aqui encosta em Engine.time_scale, e por isso o hit stop
também não passa pela carência de rede (begin_net_freeze_grace) que todo
congelamento GLOBAL do jogo precisa: o mundo segue correndo normalmente, só o
alvo atingido para.

COMO FUNCIONA
Uma marca só na tropa, `hitstop_until`, em game.animation_clock. Três lugares
leem ela, e é a soma dos três que faz a pancada PESAR:
  - TroopMovement: congelada, não marcha (o ramo fica depois de "outro" e
    knockback — quem está sendo puxado pra caverna continua a trajetória);
  - TroopCombat: congelada, não bate, e o attack_clock NÃO é re-armado — ele
    para onde estava e retoma depois, então o golpe atrasa exatamente o tempo
    do congelamento em vez de sair no instante do descongelamento;
  - TroopVisuals: pose "hurt" vencendo até o golpe em andamento, mais
    sprite.pause() no mesmo lugar do status "preso". Sem o pause o congelamento
    lê como travamento de jogo, não como pancada.

A pose de dor é GARANTIDA aqui. No golpe comum, qualquer dano dá uma piscada
vermelha e a animação completa só entra em golpes pesados; num hit stop, a pose
continua garantida para o inimigo não congelar em caminhada.

QUEM CONGELA
Só o arquétipo ALCANCE, nos 4 heróis — é a assinatura da "agulha" (ver
docs/notas/towers__tower_baseline_tuning.md). O prazo mora na régua
(tuning/tower_baseline_tuning.tres / alcance_hit_stop_seconds, hoje 0.2s) e
TowerBaselineTuning.hit_stop_seconds devolve 0 pros outros três arquétipos, que
por isso não congelam ninguém mesmo chamando o mesmo funil.

Os quatro pontos que pedem o congelamento:
  - TowerDamage._apply_tower_hit — o caminho padrão, pega o Golem do orc e
    qualquer torre futura que bata por ele;
  - o sopro do Diabrete (infernal), o caixão do vampiro e a catapulta do slime
    batem por FORA desse caminho (chamam _damage_group direto), então pedem
    _apply_hit_stop na mão.
Torre capturada e golpe sem dono (célula -1) não congelam: o caixão do ULTIMATE
da Velara cai nesse caso de propósito, e por isso continua sem hit stop.

ONLINE
Não precisou de nada. `hitstop_until` e `hurt_started` são floats no dicionário
da tropa, não estão em NetMatch._SKIP_KEYS, e _reconcile_troops copia todo
campo que chega (`for key in src: local[key] = src[key]`). O cliente lê a marca
e pausa o sprite igual ao host; a posição já vinha interpolada do host, então a
parada da marcha vem junto.

CUIDADO
Pancada em cima de pancada nunca ENCURTA o congelamento em curso (freeze só
estica). Duas torres de alcance acertando o mesmo grupo não devolvem o alvo
mais cedo que uma.
```
