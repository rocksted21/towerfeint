# Arte dos EMBLEMAS de faixa (ranqueada)

O `TierBadge` (`scripts/ui/kit/tier_badge.gd`) carrega seis emblemas próprios
para a ranqueada. A família mantém o escudo como base, com ornamentos grandes
o bastante para continuar legível no celular.

<a id="medidas"></a>
## `medidas`

```
PASTA:  res://ui/icones/faixas/
NOMES:  pedra-v2.png  bronze-v2.png  ferro-v2.png  ouro-v2.png
        rubi-v2.png  mestre-v2.png
        (minúsculo, sem acento, na ordem de RankingTuning.tier_names)

TAMANHO DA ARTE: 64 x 64 px, fundo TRANSPARENTE.

Por que 64: o cartaz da tela ONLINE mostra o emblema numa caixa de 128 px
(LobbyRankedBanner.BADGE_BOX), e o badge só aceita escala INTEIRA — 64 vira
exatamente 128. Arte de 48 ou de 80 entraria em 1,5x/1,6x e o pixel racha.
Se um dia o emblema aparecer pequeno (lista, escada de faixas), o mesmo
arquivo desce pra 64 em 1x — não fazer versão "mini" de 32, que é o mesmo
desenho ilegível.

FOLHA DE ORIGEM: `ui/icones/faixas/tier-badges-v2-atlas.png`, em 3×2. O script
`tools/generate_tier_badges.gd` recorta a folha, remove a chave verde e salva
as seis versões de 64×64 usadas pelo jogo. Os nomes sem `-v2` foram
preservados como versões antigas.

ONDE APARECE HOJE: só no cartaz da ranqueada (tela ONLINE). A tela TEMPORADA
e a lista de RANKING continuam em texto; quando a arte existir, elas são o
próximo lugar óbvio.
```

<a id="cores"></a>
## `cores`

```
As cores em `TierBadge.TIER_COLORS` tingem o nome da faixa e servem de
referência para manter a família coerente. Cada emblema ainda leva brilhos,
sombras e tons intermediários próprios.

PEDRA   #4a4d59 / #9aa0b5 / #c9cede   cinza pedra, cinza claro, branco frio
BRONZE  #7a4a24 / #c87d43 / #ffd9a0   marrom, bronze, areia clara
FERRO   #3b4763 / #c3cddf / #54c9ff   azul aço escuro, aço claro, ciano
OURO    #a9782c / #ffd36b / #fff1c2   âmbar, ouro, creme
RUBI    #8a2242 / #ff4f7b / #ffd0dc   vinho, rosa rubi, rosa claro
MESTRE  #5a2c8a / #a86bff / #e6d0ff   roxo fundo, roxo, lilás claro
```

<a id="arte"></a>
## `arte`

Os seis emblemas pixel art v2 estão em `ui/icones/faixas/`, todos em 64×64,
com fundo transparente. A família segue a escada de ornamentos desta nota:
PEDRA com entalhes, BRONZE com ornamento de metal, FERRO com barra, OURO com
asas, RUBI com coroa e MESTRE com ornamentos laterais. Para recortar os PNGs
novamente, rode na raiz do projeto:

```sh
godot --headless --path . --script res://tools/generate_tier_badges.gd
```

O `TierBadge` já carrega cada arquivo pelo nome da faixa, sem configuração
adicional. Se algum PNG for substituído por arte externa, mantenha o mesmo
nome, tamanho e transparência descritos em [`medidas`](#medidas).
