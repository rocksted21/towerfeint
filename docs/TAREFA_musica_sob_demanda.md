# TAREFA: música sob demanda + tela de load da partida

> Receita escrita em 2026-09-10 por outra sessão, que já mediu tudo que está
> aqui. **Leia inteiro antes de escrever a primeira linha.** Os números não são
> estimativa — foram medidos com sonda no jogo rodando.

---

## 1. Por que isso existe

O build web do jogo (itch.io) **recarrega sozinho no celular**, em hora
aleatória da partida. No PC nunca acontece. Não é rede, não é bug de jogo: é o
navegador matando a aba por memória. O teto prático do Safari/Brave no iPhone
fica entre 300 e 450 MB por página; o jogo estava em **836 MB** (586 MB de
textura + 250 MB de heap).

A parte da textura já foi resolvida hoje (ver `scripts/data/lazy_art.gd` e
`docs/notas/data__lazy_art.md`): 310 MB presos por `preload` em `const` viraram
45 MB carregados sob demanda.

**Esta tarefa é a parte do heap.** Medido, exato:

| | faixas | RAM |
|---|---|---|
| hoje, o tempo todo, desde o boot | 34 | **75,3 MB** |
| alvo no menu | 1 | **1,7 MB** |
| alvo na partida | ~6-8 | **~13-17 MB** |

Causa: `scenes/audio/MusicManager.tscn` é um **autoload**, e as 34 faixas estão
penduradas nele como `ext_resource`. `AudioStreamMP3` guarda o arquivo mp3
INTEIRO na RAM. Tocam 1 ou 2 por vez; as 34 ficam carregadas o jogo todo.

O `AudioManager` (213 sons curtos, 2,9 MB) **está certo, não mexa nele.**

---

## 2. O que o usuário pediu, com as palavras dele

> "não tem como liberar por exemplo a música do menu de início de jogo quando
> começar a partida? solta da memória ela? e quando voltar pro menu ela volta.
> deveria fazer uma tela de load pra partida, e carregar somente as músicas do
> hino escolhido em BUILDS, a música do ultimate, 2 músicas calmas e 2
> agressivas, porque a partida tem no máximo 7 min, não vamos usar todas."

Está certo. Duas coisas que o plano dele não previu e que você PRECISA
respeitar (detalhadas na seção 5): o **índice de faixa viaja pela rede no
online**, e a **faixa do ultimate não pode carregar na hora do clique**.

---

## 3. Regras do projeto que valem aqui

- **Modularize.** Arquivo novo em vez de inchar os grandes. `music_manager.gd`
  já tem 659 linhas.
- **Comentário mora em `docs/notas/`.** No `.gd` fica uma linha de resumo e um
  ponteiro `## ver docs/notas/<arquivo>.md#ancora`. Siga o formato dos que já
  existem.
- **Tuning vira `.tres` editável no Inspector**, não `const` no código.
- **Texto de tela: o mínimo possível, abreviado, LETRA GRANDE.** É jogo de
  celular. Não cabe grande = resuma o texto, nunca diminua a fonte.
- **Nada de símbolo unicode na fonte pixel** (⚙ ▶ → emoji viram tofu no
  celular). Desenhe em `_draw()` ou use PNG.
- **Toda tela de menu usa o UIKit** (`scripts/ui/kit/ui_kit.gd`).
- **Não rode o jogo pra "ver se ficou bom"** — o usuário economiza tokens. Rode
  só as bancadas da seção 7.

---

## 4. O que fazer

### 4.1 `scripts/audio/lazy_audio.gd` (NOVO)

Espelho do `scripts/data/lazy_art.gd` (leia ele primeiro, copie a forma):

```gdscript
extends RefCounted
## Sem class_name de propósito — quem usa dá preload, é a convenção do projeto.

static var _streams: Dictionary = {}   # caminho -> AudioStream
static var _fixas: Dictionary = {}     # caminho -> true (não solta no aparo)

static func stream(caminho: String) -> AudioStream
static func fixar(caminhos: Array) -> void      # carrega e marca como fixa
static func aparar(manter: Array) -> void       # solta tudo que não é fixa nem está em `manter`
static func soltar_tudo() -> void
```

`aparar()` é o que mantém o teto: as faixas de playlist (calmas/agressivas)
entram e saem, as fixas (hino + ultimate dos 2 heróis) ficam.

### 4.2 `scenes/audio/music_track.gd` — o campo vira caminho

```gdscript
@export_file("*.mp3", "*.ogg", "*.wav") var musicas: Array[String] = []
```

**Confirme no editor que o `@export_file` propaga pro elemento do array**
(deve aparecer um seletor de arquivo por linha, e aceitar arrastar o mp3 do
painel de arquivos). Se o Godot 4.7 não propagar, implemente
`_get_property_list()` na mão com `PROPERTY_HINT_FILE` — **o usuário arrasta
mp3 pelo Inspector, esse fluxo não pode morrer.** Ele é DJ, som é pilar do
jogo dele.

Adicione ao MusicTrack:
```gdscript
func stream_at(indice: int) -> AudioStream   # LazyAudio.stream(musicas[indice])
```

### 4.3 `scenes/audio/MusicManager.tscn` — converter o .tscn

Os `ExtResource` de áudio viram string. **Script pronto** (confira o resultado
com `git diff` antes de seguir):

```python
import re
p='scenes/audio/MusicManager.tscn'; t=open(p,encoding='utf-8').read()
ids={m.group(2): m.group(1) for m in re.finditer(
    r'\[ext_resource type="AudioStream" uid="[^"]*" path="(res://[^"]+)" id="([^"]+)"', t)}
# 1) trocar as listas
def conv(m):
    itens=re.findall(r'ExtResource\("([^"]+)"\)', m.group(1))
    if not all(i in ids for i in itens): return m.group(0)
    return 'musicas = Array[String]([%s])' % ', '.join('"%s"'%ids[i] for i in itens)
t=re.sub(r'musicas = Array\[AudioStream\]\(\[(.*?)\]\)', conv, t)
# 2) apagar os ext_resource de audio, que agora ninguem usa
t=re.sub(r'\[ext_resource type="AudioStream"[^\]]*\]\n', '', t)
open(p,'w',encoding='utf-8').write(t)
```

Depois disso o `MusicManager.tscn` não deve ter **nenhum** `ext_resource type="AudioStream"`.
Confirme com `grep -c 'type="AudioStream"' scenes/audio/MusicManager.tscn` → `0`.

### 4.4 `scenes/audio/music_manager.gd` — carregar na hora de tocar

Pontos exatos que tocam `track.musicas` (são só 3):

- `_pick_random_stream(track)` (linha ~496) — sorteia índice. Passa a devolver
  `track.stream_at(index)`. A lógica de "não repetir a última" **não muda**:
  ela roda sobre `musicas.size()`, que continua sendo a lista COMPLETA.
- `_on_net_music(track_name, index)` (linha ~432) — `track.musicas[index]`
  vira `track.stream_at(index)`. A validação `index >= track.musicas.size()`
  continua valendo igual.
- `_start_stream(track, stream)` (linha ~456) — **não muda nada**, continua
  recebendo um `AudioStream` pronto.

API nova (pública, chamada pela tela de load e pela volta ao menu):

```gdscript
func preparar_partida(hino_azul: String, hino_vermelho: String) -> void
## Carrega e FIXA: os 2 hinos escolhidos + os 2 ultimates dos heróis da
## partida. Depois chama LazyAudio.aparar([]) — solta menu e todo o resto.

func preparar_menu() -> void
## Fixa só a faixa do "Menu" e apara o resto. Chamar em todo caminho que
## volta pro título/loadout (title_screen, hero_select, match_ui_game_over,
## net_endgame — procure por change_scene_to_file("res://scenes/ui/Title.tscn")).
```

`preparar_partida` recebe o NOME do nó de hino (ex.: `"Hino_Zarak_Variante1"`),
não o caminho do mp3 — quem sabe qual hino o jogador escolheu no BUILDS é o
loadout. Veja `scripts/data/hero_anthems.gd` e a nota
`docs/notas/` correspondente pra descobrir como o hino escolhido é lido hoje
(`MatchConfig` guarda a escolha; a escolha do hino é LOCAL, não viaja pela
rede — ver a memória "Hino no ultimate").

**Teto de faixas de playlist:** depois de `_start_stream`, chame
`LazyAudio.aparar([faixa_atual, faixa_anterior])`. As duas porque o crossfade
(`FADE_SECONDS = 0.8`) toca as duas ao mesmo tempo — soltar a anterior no
meio do fade corta o som.

### 4.5 A tela de load

Hoje **não existe** nenhuma, e são 5 portas entrando na `cena2`:

```
scripts/ui/title_screen.gd:131
scripts/ui/hero_select.gd:288
scripts/ui/hero_select_online_sync.gd:110   (const MATCH_SCENE)
scripts/ui/lobby_screen.gd:406              (const MATCH_SCENE)
scripts/ui/match_ui_game_over.gd:132        (revanche)
scripts/net/net_endgame.gd:101
```

Faça **uma porta só**: `scripts/ui/match_load.gd` com
`static func abrir(tree: SceneTree) -> void`, e troque os 6 pontos acima pra
chamar ela. Ela leva pra `scenes/ui/MatchLoading.tscn`, que:

1. carrega a música da partida (`MusicManager.preparar_partida(...)`);
2. **carrega a arte dos 2 heróis** — as cenas de tropa e as 4 torres de cada um
   (`TroopArt.body_scene()` / `TowerScenes.roster()`, ver
   `docs/notas/data__lazy_art.md`). Isso mata o engasgo no primeiro esqueleto
   que nascer, que é o risco que sobrou da mudança de arte de hoje;
3. só então `change_scene_to_file("res://scenes/cena2.tscn")`.

**Espere pelo menos 2 `process_frame` entre cada etapa** pra tela desenhar —
senão ela carrega tudo num quadro só e o jogador vê a tela congelada.

**No online a tela de load precisa dos DOIS heróis.** Em `hero_select_online_sync`
e `lobby_screen` os dois já estão em `MatchConfig.player_hero` / `ai_hero`
quando a troca de cena acontece — confirme antes de usar. Se o inimigo ainda
não chegou, carregue só o local e deixe o do inimigo cair sob demanda.

Visual: mínimo. UIKit, letra grande, uma palavra. Nada de barra de progresso
falsa.

---

## 5. As três armadilhas

1. **Índice de faixa viaja pela rede.** No online o HOST sorteia e manda
   `send_music(caminho_do_no, indice)`; o cliente toca `musicas[indice]`. Por
   isso a lista de caminhos tem que continuar **completa e na mesma ordem** nos
   dois aparelhos — nunca corte a lista, só o que está carregado. Se o cliente
   receber um índice que não está carregado, ele carrega na hora: acontece
   durante o crossfade de 0,8s, ninguém percebe.

2. **A faixa do ultimate NÃO pode carregar no clique.** Ela entra no clique e o
   golpe cai num quadro exato (`begin_ultimate_stinger`, linha ~245). Por isso
   ela é FIXA, carregada na tela de load. Se você deixar sob demanda, o golpe
   sai fora do tempo e o usuário vai notar na hora.

3. **O editor do Godot aberto reescreve o `project.godot`** por cima e engole
   edição feita por fora. Se precisar mexer nele, feche o editor antes. (Foi
   assim que a linha `renderer/rendering_method.web="gl_compatibility"` sumiu
   duas vezes — confira que ela ainda está lá antes de exportar.)

---

## 6. O que NÃO fazer

- Não mexa no `AudioManager` — os 213 sons dele custam 2,9 MB, está certo.
- Não troque mp3 por ogg "pra economizar": Ogg Vorbis também guarda o buffer
  inteiro na RAM, não muda nada.
- Não mexa em textura, compressão de import, nem no `export_presets.cfg`. Isso
  é outra conversa, com decisão do usuário pendente.
- Não apague o autoload `MemProbe` — é a sonda que mede se isso funcionou.
- Não invente faixa nem mexa em volume/mixagem. As faixas chegam prontas.

---

## 7. Como conferir (nesta ordem)

Binário do Godot nesta máquina (versão Steam):
```
"$HOME/Library/Application Support/Steam/steamapps/common/Godot Engine/Godot.app/Contents/MacOS/Godot"
```

1. **Compila?** Edite a lista `FILES` em `tools/CompileCheck.gd` com os
   arquivos que você mexeu e rode
   `"$G" --path . res://tools/CompileCheck.tscn`. Tem que sair
   `COMPILE CHECK: 0 arquivo(s) com erro`.
2. **Roda?** `"$G" --path . res://tools/SmokeRun.tscn -- orc slime 25 30` e
   `"$G" --path . res://tools/UiPoke.tscn`. Qualquer `SCRIPT ERROR` na saída é
   regressão (ignore `orbit_eye.gd:79`, é artefato da bancada). **Isto é
   obrigatório** — chamada `game.<nome>` pra função que mudou de dono só
   estoura rodando, o compilador não vê.
3. **Baixou mesmo?** Escreva uma sonda temporária que soma
   `stream.data.size()` de todo `AudioStream` pendurado em
   `/root/MusicManager` e imprime o total. Hoje dá **75,3 MB**. Depois da
   mudança tem que dar **~1,7 MB no menu**. Apague a sonda depois.

---

## 8. Quando terminar

- Escreva `docs/notas/audio__lazy_audio.md` e a nota da tela de load, no
  formato dos que já existem em `docs/notas/`.
- Atualize a memória `project_web_export_mobile.md` com o número novo de heap.
- Diga ao usuário o número final medido (menu e partida), não "deve ter
  melhorado".
