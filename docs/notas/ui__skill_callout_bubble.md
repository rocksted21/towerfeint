# Notas de `scripts/ui/skill_callout_bubble.gd`

<a id="cabecalho"></a>
## `cabecalho`

BALÃO DA FALA DA SKILL (2026-09-28). Pedido: a skill é a versão júnior do
ULTIMATE, então merece um "anúncio" pros dois jogadores — o herói falando num
balão de quadrinho, com a fonte do jogo. O áudio da fala vem depois (ele vai
gravar as vozes); a frase de cada skill já é a deixa pra casar com ele.

- Nasce em `HeroSkills.use` quando a skill SAI de verdade (host), e o host
  grava `"skcall"` no vfx do retrato (`net_match.record_skill_callout`); o
  cliente e a plateia tocam em `net_vfx_replay` -> `HeroSkills.callout`.
  EXCEÇÃO (2026-09-28): o CHAMADO do Zarak fala só quando chega na torre e
  começa a conjurar, não já ao sair — ver
  `docs/notas/heroes__hero_skill_call.md#fala-na-conjuracao`.
- Papel creme, borda na cor do TIME (quem fala), PressStart2P 18 sem contorno,
  canto `UIKit.BLOCK_CORNER`, rabinho apontando pra cabeça do herói. Segue o
  herói (na base ou já descendo pra lane) e não sai da tela.
- SEM freeze, sem zoom, sem holofote: isso é do ULTIMATE; a skill é menor.
- Relógio de PAREDE (vive `callout_seconds`, 2,2 s) e morre sozinho; um balão
  novo do mesmo time derruba o velho.
- Frases no `hero_skill_tuning.tres` -> `callout_lines` (por skill: drum,
  charm, call, fuse). Inglês em `lang_en.gd` (o Label traduz sozinho).
  Propostas por Claude: BATAM FORTE! / VEM COMIGO! / SOLTEM TUDO! / JUNTEM-SE!

## icone

2026-09-29: `setup(..., icon)` opcional — ícone em escala 1 à ESQUERDA da frase
(HBox). O ATAQUE usa com o ícone dele (`tower_assault_call.gd`); a skill segue sem.
