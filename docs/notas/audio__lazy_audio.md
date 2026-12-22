# Notas de `scripts/audio/lazy_audio.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
lazy_audio.gd — carregador preguiçoso de música (2026-09-10).

POR QUE EXISTE. Ver docs/TAREFA_musica_sob_demanda.md pro pedido original
("libera a música do menu quando a partida começa?"). A sonda mediu: as 34
faixas do MusicManager.tscn (calmas, agressivas, hinos, ultimates de 4
heróis) somavam 75,3 MB de heap, o tempo TODO, desde o boot — porque cada
uma era um `ext_resource` pendurado no MusicTrack, e `AudioStreamMP3` guarda
o arquivo MP3 INTEIRO em `data` (Array[byte]). Uma partida toca no máximo
6-8 dessas faixas.

O QUE MUDOU. Mesmo remédio de scripts/data/lazy_art.gd, aplicado a áudio:
MusicTrack.musicas virou Array[String] (caminho), e quem quer tocar chama
LazyAudio.stream(caminho), que faz load() na primeira vez e guarda em
`_streams`. Diferença pro LazyArt: aqui existe um segundo dicionário,
`_fixas` — algumas faixas (hino escolhido, ultimate) NÃO podem esperar o
load acontecer na hora que tocam (ver armadilha 2 da tarefa: o ultimate
"cai" num quadro exato), então são carregadas ANTES, na tela de load
(scripts/ui/match_loading.gd), e ficam protegidas contra o aparo normal.

MEDIDO DEPOIS (tools/AudioMemProbe.gd, apagada depois de conferir): menu
1,74 MB (1 faixa) — bateu o alvo de ~1,7 MB. Logo depois de
preparar_partida() + play_match_start(), 9,95 MB em 5 faixas (2 hinos + 2
ultimates fixados + a 1ª calma tocando) — sobe pra ~13-17 MB conforme mais
calmas/agressivas entram e saem da playlist, dentro do alvo de 6-8 faixas
vivas ao mesmo tempo.
```

<a id="fixar"></a>
## `fixar`

```
Marca um conjunto de caminhos como "não solta no aparo" — SUBSTITUINDO o
conjunto anterior, nunca acumulando. Isso é o ponto mais fácil de errar
aqui: se `fixar` acumulasse, trocar de partida pro menu (preparar_menu)
nunca esqueceria os hinos/ultimates da partida anterior, e o heap do menu
não voltaria a 1,7 MB — cresceria a cada partida jogada. Por isso
`preparar_partida` e `preparar_menu` chamam `fixar` com o conjunto INTEIRO
que precisam, cada vez, e não "fixar mais isso aqui".
```

<a id="aparar"></a>
## `aparar`

```
Chamada depois de toda troca de faixa (`music_manager._start_stream`) com
[faixa_atual, faixa_anterior] — as DUAS, porque o crossfade (FADE_SECONDS =
0,8s) toca as duas ao mesmo tempo; soltar a anterior no meio do fade corta
o som (é literalmente o áudio saindo do alto-falante enquanto o buffer que
o alimenta desaparece). Também chamada com `[]` por preparar_partida/
preparar_menu, que já fixaram tudo que querem manter — nesse caso ela só
solta o que sobrou fixo/tocando da fase anterior (a playlist toda do menu
ou da partida que acabou).
```
