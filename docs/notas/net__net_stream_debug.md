# Notas de `scripts/net/net_stream_debug.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
(sem class_name de propósito: quem usa faz preload — ver o consumidor.
class_name depende do cache de classes globais do editor ter varrido o
arquivo, e um arquivo NOVO só entra nesse cache depois de uma varredura;
até lá o editor acusa "Identifier not declared" em quem chama.)
net_stream_debug.gd — só diagnóstico do stream online (host -> cliente).
Nada aqui roda com NetMatchTuning.debug_log_stream_stats desligado; existe
pra UMA rodada de teste responder de onde vem o lag que piora conforme a
partida avança (ver a memória do projeto), sem espalhar print/medida pelo
net_match.gd.

O que ele mede que o log antigo não media:
  1. TAMANHO do pacote de verdade (bytes que saem pela rede, já com
     gzip+base64 — ver NetManager.last_snapshot_bytes). O benchmark
     sintético (tests/net_lag_diagnostic.gd) só media TEMPO, e ainda por
     cima com "tower_fx" VAZIO — justo o campo mais gordo do retrato real.
  2. QUAIS CHAVES pesam nesse pacote (top 3). É o dado que decide onde
     cortar em vez de chutar.
  3. O que a própria Fusion diz: RTT e os monitores de Performance que ela
     registra ("Fusion/Sent (Bps)", "Fusion/Received (Bps)", "Fusion/
     Service (us)"...). RTT SUBINDO ao longo da partida = fila entupindo no
     transporte (o pacote é grande/frequente demais); RTT parado com o
     cliente atrasado = o problema é do outro lado (CPU do cliente).
```

<a id="heaviest-keys"></a>
## `heaviest_keys`

```
"chave=bytes" das _TOP_KEYS chaves mais gordas do pacote, medidas no texto
cru (antes do gzip) — é a proporção que interessa, não o número absoluto.
Só é chamado 1 a cada `debug_log_stream_every_n` envios: var_to_str por
chave é caro demais pra rodar em todo envio.
```

<a id="heaviest-troop-fields"></a>
## `heaviest_troop_fields`

```
DENTRO de "troops_changed": quais CAMPOS de tropa pesam, somados por todas
as tropas do pacote. É o passo seguinte de heaviest_keys — ela disse que o
gordo é "troops_changed" (21624B com 9 grupos, medido no playtest de
2026-09-06); esta diz QUAL campo dentro da tropa, que é o que decide entre
cortar um campo, cortar um grupo de campos ou repensar o formato.

Devolve também `n=` (quantas tropas vieram no pacote) e `novas=` (quantas
vieram INTEIRAS, isto é, nasceram agora pro cliente) — sem isso não dá pra
distinguir "toda tropa está gorda" de "três tropas nasceram neste retrato".
```
