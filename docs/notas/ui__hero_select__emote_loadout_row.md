# Notas de `scripts/ui/hero_select/emote_loadout_row.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
emote_loadout_row.gd — o conteúdo da seção EMOTES da janela de LOADOUT
(2026-09-04, pedido do usuário: o loadout passou a ter um botão por eixo
equipável, e provocação é um deles).

─── ELE JÁ EXISTIA NO CODEX ───
Equipar provocação sempre morou na aba PROVOCAÇÕES do Codex (ver
CodexTabs.emotes/toggle_equipped). Esta linha NÃO é uma segunda
implementação: ela desenha os mesmos cartões a partir do mesmo catálogo e
chama `CodexTabs.toggle_equipped` pra mudar o estado, então as duas telas
não têm como divergir. O Codex continua sendo o lugar do CATÁLOGO (mostra
tudo, inclusive o que ainda vai destravar); aqui é o lugar do LOADOUT, ao
lado das outras coisas que se leva pra partida.

─── É DA CONTA, NÃO DO HERÓI ───
Ao contrário de TROPAS/ULTIMATES/HINO, o leque é o MESMO pros quatro heróis
(decisão do usuário 2026-09-04): provocação é o jogador falando, não o
herói — e a aba PROVOCAÇÕES do Codex equipa este mesmo conjunto sem ter
herói nenhum selecionado, então por herói as duas telas passariam a
discordar. Por isso esta linha tem `refresh()` e não `show_hero`.

─── O TETO DE VAGAS ───
O leque da partida cabe poucos botões na altura da tela (ver
Progression.emote_slots / EmoteSystem), então equipar é uma escolha: com o
leque cheio, tocar num emote novo empurra o MAIS ANTIGO pra fora em vez de
recusar o toque — regra que já era do Codex e continua sendo dele, aqui só
se chama.
```

<a id="bloco-2"></a>
## `bloco-2`

```
Contador de vagas ("EQUIPADAS 2/3") centralizado e em corpo grande, e não
a legenda miúda no canto que o usuário reprovou no print de 2026-09-04:
é a única informação da seção que o jogador PRECISA ler antes de tocar
em qualquer coisa.
```

<a id="refresh"></a>
## `refresh`

```
Redesenha a lista inteira. Mesmo motivo das linhas irmãs: são poucos
cartões, e reconstruir evita sincronizar estado cartão a cartão depois de
equipar/desequipar (que muda o selo de DOIS cartões de uma vez quando o
leque está cheio e um sai pra outro entrar).
```

<a id="bloco-4"></a>
## `bloco-4`

```
"· TODOS OS HERÓIS" mora AQUI, nesta linha em corpo 18, e não numa legenda
miúda ao lado do título: as TROPAS são por herói e a janela tem o nome do
herói no topo, então sem dizer isto o jogador supõe que o leque também é
só daquele card. É informação que muda decisão — e informação que muda
decisão vai grande, ou não vai (REGRA ZERO do CLAUDE.md).
```
