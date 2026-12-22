# Notas de `scripts/troops/projectile_spear_tuning.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
projectile_spear_tuning.gd — tuning do TEATRO da lança do Caçador Orc no
ar (ver projectile_spear.gd), num Resource editável pelo Inspector sem
mexer em código (regra do projeto, mesmo padrão de TroopVisualTuning).
Instância padrão em res://tuning/projectile_spear_tuning.tres.

Pedido do usuário 2026-09-03: a lança cambaleava livre (ver histórico —
SPIN_SPEED antigo não sincronizava com o tempo de voo, então às vezes
acertava com o CABO em vez da ponta) e o impacto lia como fraco. Troca:
ponta sempre alinhada à direção do voo (sem cambalhota), com um chacoalho
pequeno pra não ficar rígida, e um impacto mais "cravado" (crava, vibra,
estica antes de acertar, some depois).
```

<a id="art-forward-offset-rad"></a>
## `art_forward_offset_rad`

```
Orientação BASE da arte em relação ao nó raiz (que já chega travado na
direção do voo, ver "projectile.rotation" em TroopAbilities._launch_
beholder_projectile). As 3 artes de lança (Attack*_spear_back, níveis
1/2/3) têm a PONTA desenhada pra CIMA no frame usado — sem este offset a
ponta nunca aponta pra onde o voo vai, e a lança lê como "de lado" em vez
de reta (queixa do usuário 2026-09-04, ver print: "a spear tá sendo
atacada de lado... é pra ser reto"). ANTES desta correção o script já
escrevia por cima da rotação que cada cena vinha com no editor
(Spear_Nivel1 = -90°, Spear_Nivel2/3 = 0°) com só o chacoalho — cravando
a ponta sempre em pé, perpendicular ao trajeto. Um quarto de volta (90°)
resolve porque a arte aponta pra cima (-y local) e o voo é ao longo de
+x local — o SINAL certo, porém, depende de pra que lado a rotação
positiva do Godot gira nessa arte: primeira tentativa (+1.5707964) saiu
invertida (queixa do usuário 2026-09-04: "a spear está indo de trás pra
frente" — a ponta ia pro lado ERRADO, cabo liderando o voo), então o
sinal certo é o oposto.
```

<a id="embed-shake-amplitude-rad"></a>
## `embed_shake_amplitude_rad`

```
Cravada: depois de "chegar", a lança para de vez (rastro corta) e vibra
no lugar por um tempinho (a vibração é só ISTO, curta — o tempo que ela
fica visivelmente PRESA no inimigo é "stuck_duration", separado, ver
abaixo) antes de desbotar — em vez de sumir na hora.
```

<a id="stuck-duration"></a>
## `stuck_duration`

```
Quanto tempo a lança fica VISIVELMENTE CRAVADA no inimigo (seguindo o
corpo dele, ver embed_in_target/_follow_embed_target em
projectile_spear.gd) antes de começar a desbotar — pedido do usuário
2026-09-04: "presa tipo uns 2 segundos e some". Sem alvo vivo pra seguir
(morreu no mesmo golpe, ou saiu de campo) ela fica parada no último lugar
onde cravou pelo mesmo tempo, não desaparece na hora.
```
