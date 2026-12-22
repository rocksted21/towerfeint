# Notas de `scenes/audio/music_manager.gd` e `scenes/audio/music_track.gd`

<a id="musicas-vira-caminho"></a>
## `musicas-vira-caminho`

```
MusicTrack.musicas era Array[AudioStream] com ext_resource — trocou pra
Array[String] (caminho) em 2026-09-10, ver docs/notas/audio__lazy_audio.md.
`@export_file("*.mp3", "*.ogg", "*.wav")` continua dando o seletor de
arquivo por linha no Inspector (arrastar o mp3 continua funcionando) — só
quem lê o array é que muda: em vez do AudioStream pronto, é o CAMINHO, e
`stream_at(indice)` resolve pra AudioStream via LazyAudio na hora que
alguém pede.

Os 3 pontos que liam `track.musicas[i]` direto (MusicManager.tscn não tinha
mais nenhum outro) viraram `track.stream_at(i)`:
  _pick_random_stream  (sorteio local/host)      linha ~496/501
  _on_net_music         (cliente aplica o índice
                          que o host mandou)       linha ~454
A lógica de "não repetir a última" e a validação de índice (`index <
musicas.size()`) NÃO mudaram — as duas rodam sobre o tamanho da lista, que
continua completa (ver armadilha 1 da tarefa: o índice viaja pela rede, a
lista tem que ter o MESMO tamanho/ordem nos dois aparelhos).

MusicManager.tscn foi convertido com um script (ver
docs/TAREFA_musica_sob_demanda.md#4.3) que trocou cada
`musicas = Array[AudioStream]([ExtResource(...), ...])` pelo caminho
`res://` de cada um e apagou os `[ext_resource type="AudioStream" ...]` que
sobraram sem uso — `grep -c 'type="AudioStream"' MusicManager.tscn` dá 0.
```

<a id="preparar-partida"></a>
## `preparar-partida` / `preparar-menu`

```
As duas funções públicas novas (2026-09-10) que a tela de load
(scripts/ui/match_loading.gd) e as telas de menu chamam pra trocar o TETO
de música carregada — ver docs/notas/audio__lazy_audio.md#fixar/#aparar
pro mecanismo por baixo.

preparar_partida(hino_azul, hino_vermelho) recebe o NOME DO NÓ MusicTrack
(ex.: "Herois/Zarak/Hino_Zarak_Variante1"), não o caminho do mp3 — quem
decide QUAL variante é o loadout (MatchConfig.player_anthem_index via
HeroAnthems.track_for), a função só resolve o nó pro caminho de dentro
dele. Ela TAMBÉM fixa os 2 ULTIMATES, calculados aqui dentro com a MESMA
regra de HeroUltimateSystem._begin (armadilha 2 da tarefa: o grito do
ultimate não pode carregar no clique) — só o time DESTE aparelho pode ter
trocado a faixa de fábrica por um hino (HeroAnthems.ultimate_music_track_for
lê Progression local), o adversário sempre usa HeroAnthems.ultimate_track_of.
`_local_team_now()` não existe — a checagem usa o mesmo `_net_music_role()`
que o resto do arquivo já tinha (client => "red", senão "blue", que cobre
host e solo).

preparar_menu() fixa só o nó "Menu" e apara o resto — chamada no _ready()
de title_screen.gd, hero_select.gd, lobby_screen.gd e codex/codex_screen.gd
(todo `_ready` que já chamava `MusicManager.play("Menu")`), ANTES do
play(). Isso cobre TODO caminho que volta pro título/loadout por
transitividade: tutorial e game-over voltam pra Title.tscn, options_screen
e net_endgame voltam pra HeroSelect/Title — nenhum desses precisa da
própria chamada porque a tela de destino já faz.

net_endgame.gd é a exceção às "5 portas" da tarefa (seção 4.5): hoje ele só
manda pra HeroSelect.tscn/Title.tscn (nunca direto pra cena2.tscn), então
não precisou de MatchLoad.abrir() — a lista original citava a linha 101
como uma 6ª porta, mas não existe `change_scene_to_file(cena2)` nesse
arquivo.
```

<a id="ult-em-cima-de-ult"></a>
## `ult-em-cima-de-ult` (`_ultimate_track_name`, `_arm_ultimate_end`)

```
BUG achado 2026-10-01 numa bancada (clone isolado) que dispara o ULT do azul
várias vezes seguidas — desde 09-29 o ULT não tem limite (só a mana), então
um ULT pode começar com o clipe do anterior ainda tocando. A cada ULT a
partir do 2º:
  ERROR: Signal 'finished' is already connected to given callable
  'Node(music_manager.gd)::end_ultimate_stinger'

Duas raízes, um sintoma:
  1. A volta (end_ultimate_stinger, CONNECT_ONE_SHOT) ficava pendurada no
     player do clipe ANTERIOR: o ULT novo corta esse player com stop(), e
     stop() NÃO emite `finished` — a ligação sobrevivia. Com A/B se
     revezando, o 3º ULT caía no mesmo player e o connect repetia. Pior que
     o erro: se esse clipe cortado acabasse sozinho durante o fade de 0,18s,
     a volta disparava em cima do ULT novo.
  2. Sem toque nenhum na sessão (bancada), _audio_unlocked fica false, play()
     só guarda a intenção e o _active_player nunca troca — o connect caía no
     MESMO player já no 2º ULT (o provável caso da bancada, que chama
     _begin direto sem input).

E o estado perdia a trilha de antes: o 2º ULT gravava em
_pre_ultimate_track_name o nome da faixa do 1º ULT (e em
_pre_ultimate_anthem_locked o cadeado que o próprio 1º ULT tinha posto). No
fim, a "volta" tocava o clipe do ULT de novo e deixava _anthem_locked preso
em true — Calma->Agressiva travada e a placa acesa como "hino".

Conserto (a regra de 09-02 v5 continua: quem devolve a trilha é o fim
NATURAL do clipe, nunca o fim da encenação):
  - _pre_ultimate_* só é gravado quando NÃO há ULT no ar. "ULT no ar" =
    _ultimate_active E o contexto atual ainda é o que o ULT deixou tocando
    (_ultimate_track_name, gravado logo depois do play() — "" quando o herói
    não tem nó Ultimate). Se outra coisa tomou a música no meio (hino, fim de
    partida, menu), o ULT seguinte grava de novo, como antes.
  - _arm_ultimate_end() solta a volta pendente dos DOIS players e liga uma só,
    no player do clipe novo. Depois de cada ULT existe no máximo uma, no
    player do clipe que está tocando.

FORA DESTE CONSERTO (suspeita, não mexida — mesma raiz do item 1, outro
caminho): se um HINO ou o fim da partida corta o clipe do ULT, a volta fica
pendurada no player cortado até o próximo ULT; quando esse player terminar
outra música sozinho, a volta dispara e põe a trilha de antes do ULT (ex.:
Partida_Calma) por cima do hino/menu. E herói sem nó Ultimate em
MusicManager.tscn (Natureza, Reino Humano hoje) cala a trilha de fundo no
ULT e nunca devolve.

Não conferido rodando.
```

## `fim-do-ultimate` (2026-10-05)

A volta passa a ser armada em `_start_stream`, no player que realmente recebeu
áudio, e não logo depois de `play()`. O cliente online pode aguardar o host ou
o fallback antes de iniciar a faixa; a ligação antiga ficava no player da
trilha anterior e o fim do clipe deixava `_ultimate_active` ligado em silêncio.
Ultimates recebidas diretamente do host também guardam a trilha anterior e
armam a volta. A devolução continua no fim natural do áudio, nunca no fim da
encenação. Hino usado como ultimate toca uma vez; como hino normal, mantém loop.

Uma nova faixa cancela a volta pendurada do ultimate. Ultimate sem nó/faixa
configurada mantém a trilha de fundo. Fades antigos são encerrados antes de
reutilizar o player, para não parar a música recém-iniciada.

Validação: `tests/music_ultimate_restore_test.tscn`, usando os players reais,
faixas WAV curtas e o sinal `finished` natural. Cobre solo, hino no ultimate,
ultimates consecutivas, faixa ausente, menu durante o golpe, cliente com início
atrasado/fallback, ultimate recebida do host e substituição pela rede.
