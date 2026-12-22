# Game design — A MARCA (BAIT GAMES)

Fechada em 2026-09-13. O estúdio se chama **BAIT GAMES** e o símbolo é
**A MORDIDA**. Painel com os 10 conceitos que disputaram:
https://claude.ai/code/artifact/258d059a-ac84-4ad4-81d1-68824682a04c

---

## 1. Por que uma mordida

O fio comum dos jogos da casa é o mesmo: 1x1, blefe, ninguém ataca direto.
A isca é o assunto — e o logo mostra o **resultado**, não o convite: a isca
já foi mordida, e o que a dentada revela é outra cor por dentro.

Lê em um segundo, funciona em 16px e não depende de ilustração.

## 2. O bitmap oficial (16×16)

`1` = ISCA (casca), `2` = POLPA (o que a mordida abre), `.` = vazio.

```
................
.....11111......
...111111222....
..11111122222...
..111111222...2.
.111111222......
.111111222......
.111111222......
.111111222......
.111111222......
..111111222.....
..11111122222.2.
...111111222....
.....11111......
................
................
```

As duas migalhas soltas à direita **fazem parte do logo**. Sem elas o
desenho vira uma lua crescente.

## 3. Paleta

| papel | nome | hex | onde usa |
| --- | --- | --- | --- |
| casca | ISCA | `#2EE6C4` | o corpo do símbolo e a palavra |
| dentro | POLPA | `#FF3D7F` | só a região mordida e as migalhas |
| noite | FUNDO | `#0E1520` | chapado atrás do ícone de loja |
| osso | OSSO | `#DFF2FF` | versão de uma cor só (carimbo, selo) |

POLPA é a cor do acento — **nunca** vira cor de fundo nem de texto corrido.

## 4. Regras de uso

1. **Escala inteira, sempre.** Todo PNG sai de `gerar_marca.py` em múltiplo
   exato do bitmap (×1, ×2, ×12, ×32, ×64). Redimensionar em editor com
   suavização borra o pixel e mata a marca.
2. **Respiro de 2 pixels do bitmap** (isto é, 2 células, não 2px de tela) em
   volta do lockup. Nada encosta.
3. **A palavra usa a fonte pixel da casa** (8×10, traço de 2px), a mesma do
   painel. Nunca trocar por fonte de sistema.
4. **Deitado por padrão** (ícone + BAIT GAMES). O empilhado é pra espaço
   quadrado (avatar, selo de fim de partida).
5. Em uma cor só (impressão, marca d'água), usar OSSO — a mordida continua
   legível pelo recorte.

## 5. Arquivos

`marca/` — gerado por `tools/marca/gerar_marca.py`:

| arquivo | pra quê |
| --- | --- |
| `icone_1024/512/192.png` | loja (Play/App Store), avatar |
| `icone_alpha_512.png` | sem fundo, pra compor |
| `favicon_32/16.png` | aba do navegador, build web |
| `icone_mono_512.png` | uma cor só |
| `lockup_h.png` / `lockup_h_fundo.png` | assinatura deitada |
| `lockup_v.png` | assinatura empilhada |
| `wordmark.png` | só a palavra |
| `youtube_simples_1920x1080.png` | capa 16:9 só com a marca |
| `youtube_elenco_1920x1080.png` | capa 16:9 com os quatro heróis |
| `youtube_banner_2560x1440.png` | arte do canal no YouTube |
| `youtube_banner_elenco_2560x1440.png` | arte do canal com o elenco nas beiradas |
| `perfil_simples_1080.png` | foto de perfil — a que deve ir no ar |
| `perfil_halo_1080.png` | perfil com luz e anel, pra capa de destaque/story |

**Avatar não leva a palavra.** No Instagram a foto de perfil aparece com
~110px no feed e ~38px nos comentários: qualquer texto ali vira borrão, e a
mordida sozinha continua reconhecível. Sai de
`tools/marca/gerar_perfil.py`, já compensando o peso do símbolo — as migalhas
alargam a caixa pra direita, e centralizar pela caixa jogaria o disco pra
esquerda dentro do recorte circular.

Tudo isso sai de `tools/marca/gerar_youtube.py`. Duas medidas diferentes que
não dá pra trocar uma pela outra:

- **capa / miniatura de vídeo**: 16:9, mínimo 1024x576 — as nossas são
  1920x1080, imagem inteira visível;
- **arte do canal**: 2560x1440, mas cada aparelho corta uma faixa do meio. Só
  **1546x423 no centro** aparece em todos eles; 2560x423 aparece no
  computador; o resto, só na TV. Por isso a marca fica no miolo e o elenco vai
  pras beiradas — no celular a pessoa vê a marca limpa, no computador ganha os
  heróis, e nada nunca aparece cortado pela metade.

Regerar tudo:

```bash
python3 tools/marca/gerar_marca.py
```

`marca/` e `itch/` têm `.gdignore`: são material de divulgação, não podem
entrar no `.pck` (o ícone de 1024 e o zip da build somam dezenas de MB, e o
tamanho do pck já derrubou a build web uma vez). O que o JOGO usa mora em
`ui/logo/` — `bait_games_lockup.png` e `bait_games_icon_16.png`, também
gerados pelo mesmo script.

## 5.1 Dentro do jogo

`StudioMark` (`scripts/ui/kit/studio_mark.gd`) monta o selo; a tela de título
o ancora no rodapé em escala 2. Ver `docs/notas/ui__kit__studio_mark.md`.
A marca do JOGO continua sendo `GameLogo` — as duas não se misturam.

## 6. O que ficou de fora

- **Cor**: testadas POLPA (escolhida), CASCA (só contorno rosa) e SOMBRA
  (metade de baixo rosa). As duas perdedoras seguem no painel, é um clique.
- **O ABISSAL** (peixe-lanterna 24×24 com a luz virando anzol) ficou bonito
  mas é ilustração: não sobrevive a 16px sem virar outro desenho. Guardado
  como arte de capa/splash, não como logo.
- **Nome**: "Bait Studio" está queimado — existe um estúdio de motion design
  em Cardiff com o nome e os handles. Por isso GAMES entra travado no
  desenho, não como acessório.
