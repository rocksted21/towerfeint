# Notas de `scripts/ui/target_verb_aim.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
target_verb_aim.gd — a mira dos verbos que agem numa torre que JÁ EXISTE
(2026-09-23): EVOLUIR, ENVIAR, CAPTURAR, VENDER. É a irmã da TouchPlaceAim
(torre nova): as duas terminam na mesma barra do meio (VerbBar).

FLUXO
  1. Dock arma o verbo (_select_action). EVOLUIR e ENVIAR moram na dock
     direita desde 2026-09-23 (vagas do MENTIR e do JUNTAR); CAPTURAR já
     morava; VENDER é a moeda que divide o slot com o ULTIMATE.
  2. tick() marca a PRIMEIRA torre que serve (ordem de game.towers = ordem em
     que foram erguidas — a mesma torre que a aula EVOLUIR aponta).
  3. Toque numa torre acesa troca a marcada; toque em qualquer outro ponto
     larga a mira; toque na DOCK larga a mira em silêncio e deixa o botão
     receber o toque (trocar de verbo = um toque só).
  4. A barra sela: commit(false) = verdade, commit(true) = mentira. O caminho
     é o MESMO que o menu da torre usava (_queue_tower_menu_action):
     selected_action = verbo (ou a mentira dele) + _plan_at (host) ou
     client_send_click (cliente online). Nada novo na rede.

ATALHO: tocar numa torre SUA sem nada armado arma o EVOLUIR já com ela
marcada (instinto de quem joga tower defense). ENVIAR e VENDER ficam só na
dock pra ninguém perder torre sem querer (o usuário já tinha errado VENDER
por ENVIAR no menu antigo). A Forja continua sem reagir a toque solto;
CAPTURAR é da dock.

CORPO DA TORRE: o sprite sobe acima do pé; _target_under() aceita o toque
até `target_frame_rise_cells` células acima da torre (a mesma faixa que a
moldura abraça).

DOCK APAGADA SEM ALVO: has_target() responde (cache de 0,5 s por verbo) e o
MatchUIHud._refresh_dock apaga EVOLUIR/ENVIAR/CAPTURAR sem torre servindo —
só na janela de decisão. No combate não: o clique lá é GUARDADO e a torre
pode existir quando a janela abrir.

TIME LOCAL: a validade do alvo mora em OrderPlanning.is_valid_target, que
passou a usar _local_build_team() em EVOLUIR/CAPTURAR (antes "blue" fixo, que
só não mordia porque o cliente evoluía pelo menu, que não passava por lá).
```
