# TAREFA — fazer torre nova do Slime

Esta folha é a receita que sobrou de acertar a base — cada passo aqui existe
porque um erro custou caro. **Ela serve pros três tipos que faltam.**

## O placar — 6 de 12 prontas

| tipo | n1 | n2 | n3 |
|---|---|---|---|
| **base** (`Torre_Slime_MeleeBase`) | ✅ | ✅ | ✅ |
| **elite** (`Torre_Slime_MeleeEspecial`) | ✅ | ✅ | ✅ |
| **alcance** (`Torre_Slime_Alcance`) | falta | falta | falta |
| **especial** (`Torre_Slime_Especial`, a Rainha) | falta | falta | falta |

As 9 que faltam ainda estão com a arte velha de recipiente, cada uma na sua
cena e na sua pasta `tilesets/torres_recorte/Torre_Slime_<tipo>_Nivel<N>/`.

**Uma peça por vez** — mas é pra fazer as 9. Fechar os 3 níveis de um tipo antes
de passar pro próximo, porque o n2 e o n3 nascem do n1 aprovado por img2img.

Ordem sugerida: **elite → alcance → especial**. A especial (Rainha) por último
porque ela não atira, só gera tropa, e é a mais diferente de todas.

---

## 0. Ler antes de gerar qualquer coisa

**A receita mudou em 2026-09-14: o caminho é `create_character` mode v3 (seção
15 do GAMEDESIGN_torres.md), 4 gerações por torre.** A seção 14 (`create_image_pro`,
20-25 por leva) está marcada como superada — as 4 torres n1 do Slime custaram
~450 por ela e 13 pela 15. Não abrir leva de contato nova sem ler a 15 antes.

Três coisas da 15 que o caminho velho não tinha: gerar DO ZERO por prompt (nunca
mandando arte nossa de referência), dizer explícito que NÃO é criatura (é gerador
de humanoide), e as 8 direções virem de graça.

### 0.1. Leitura de apoio

- `docs/GAMEDESIGN_torres.md` — **seções 8 a 13 mandam mais que as antigas.**
- `docs/notas/torres__slime_base_n1.md` — a base inteira, passo a passo.

## 1. O eixo aprovado

**TONEL EM PÉ.** Madeira vinho escura com aros de ferro, gosma verde
transbordando pela borda e escorrendo pela madeira, poça de gosma no pé.

O que muda de um tipo pro outro é o que o `GAMEDESIGN` seção 2 manda: **altura =
alcance, vão embaixo = ponto cego**. A cor, a textura e o verbo continuam do
herói. O tonel é a linguagem do Slime; a silhueta é do arquétipo.

## 2. TORRE É VERTICAL

A tabela da seção 2 manda `melee_base` ser "rasteira e espalhada". **Ignorar
isso.** Foi essa regra que deixou tudo quadrado e fez o usuário abrir conversa
nova. Toda torre nasce **32 de largura × 64 de altura**, em pé.

## 3. Tamanhos que funcionaram na base

| nível | altura da arte | % da caixa |
|---|---|---|
| 1 | 37px | 57% |
| 2 | 46px | 71% |
| 3 | 54px | 84% |

Largura sempre ≤ 29. Nenhum encosta na borda.

## 4. Paleta — ela OFERECE, não força

**NÃO rodar `tools/palette/paleta_torre.py slime` sozinho.** Ele lê
`paletas/slime.gpl`, que é a rampa da CRIATURA e é **teal** — entrega arte
ciano. (Bug aberto, seção 11 do GAMEDESIGN.)

E mesmo com paleta boa: o modelo **escolhe** dentro dela. Os primeiros n2/n3
saíram cinzas usando 100% cores da paleta — ela tinha o vermelho e os cinzas, e
ele pegou os cinzas.

**Regra:** forçar as cores da peça anterior JÁ APROVADA. Pra o Slime existe
`paletas/torre_slime_n1.png` (21 cores, tiradas do `corpo.png` do n1). Montar
uma dessas pra cada torre nova assim que o nível 1 dela for aprovado.

## 5. Gerar

- `view="low top-down"`, `outline="single color black outline"`,
  `shading="flat shading"`, `detail="low detail"`, `no_background=True`
- no texto, SEMPRE: `clearly TALLER THAN IT IS WIDE, standing upright like a
  tower, not squat, not wide` — sem isso ele deita a peça
- e sempre: `DARK weathered blackened wood` + `no ground, no base plate, no
  shadow, floating on transparent background`
- **peça pequena se GERA pequena.** Reduzir arte de 49px pra 24px esfarela a
  borda. Gerar no quadro do tamanho alvo.
- **níveis 2 e 3 por img2img com o init PRÉ-ESTICADO.** Com o init no tamanho do
  n1 e força 110-140, os 6 primeiros saíram do mesmo tamanho do n1 — o modelo
  copia o footprint. Esticar o n1 pra altura alvo antes e usar força 160.

## 6. MEDIR o tom antes de aprovar

"Tá fora de tom" virou número. Comparar a peça nova com as torres em campo:

| | luz | laranja |
|---|---|---|
| alvo (torres do jogo) | 73 | 50% |

Medir também **"vermelho vivo"** na madeira (hue < 25 ou > 340, sat > 0.35): o
n1 aprovado tem 65%. Abaixo de 50% a peça já lê como de outra família.

Receita das duas medições na seção 10 do GAMEDESIGN.

## 7. Separar em camadas — SEMPRE

Todo nível tem exatamente dois arquivos, os dois recortados na MESMA caixa 32×64
com o pé no fundo, os dois na mesma `position = Vector2(0, -16.5)`:

- `escorre_n<N>.png` — a folha de animação (corpo + gosma)
- `tapete.png` — a poça no pé

### O TAPETE É DO HERÓI, NÃO DO NÍVEL

**`tapete.png` é o MESMO arquivo copiado em todos os níveis.** O usuário bateu
nisso: *"nv1 tem gosma no chão, pq as outras não têm?? segue um padrão"*.

Não é capricho de organização: **o PixelLab nunca devolve o tapete** — o img2img
come a poça toda vez. Se o tapete dependesse da geração, algum nível sai sem.
Sendo camada copiada, é impossível esquecer.

E ele passa na regra "SEM CHÃO" (seção 4) porque poça de gosma **não é terreno**,
é do herói — serve igual em Cursed, Forest e Cave.

## 8. Animar com `tools/monta_nivel.py`

```
python3 tools/monta_nivel.py <prefixo_dos_quadros> <corpo.png> <saida.png>
```

Manda o sprite INTEIRO pro `animate_image` (o modelo vê o barril e desenha a
gosma no contexto certo), e o script:

1. recola o corpo original por cima de cada quadro
2. aproveita só os pixels da rampa de verde
3. **corta tudo acima da borda** — ele entende "escorrer" como JATO e manda um
   espeto verde pra cima
4. monta vai-e-volta (14 quadros), que dá a menor emenda
5. roda dois `assert`: a silhueta é idêntica em todos os quadros (senão o
   contorno de time treme) e madeira só pode virar gosma

**Nunca deixar a IA animar a torre sozinha.** `animate_image` não é rig — ele
redesenha tudo a cada quadro, e o tonel encolheu de 25×35 pra 19×25 num teste.
Nenhum prompt conserta e `last_frame` só atenua.

**E nunca fazer animação por ciclo de paleta.** Já foi tentado: o brilho andando
dentro do traço dá loop perfeito e o usuário matou na hora — *"parece um shader
feito na Godot"*. Líquido precisa a FORMA mudar.

## 9. Montar a cena

Dois nós dentro de `torre1/Nivel<N>`, **nesta ordem**:

```
tile_001   AnimatedSprite2D   14 quadros, autoplay, speed 8.0   <- COM contorno
tapete     Sprite2D                                             <- SEM contorno
```

O tapete vem **depois** de propósito, por dois motivos:

1. `TowerOutline._apply_material` só pega `TileMapLayer` e `AnimatedSprite2D`,
   então o `Sprite2D` não ganha contorno — o time não vira um anel colorido em
   volta da poça.
2. Desenhado na frente, ele cobre o pé do contorno do corpo. Com o tapete
   ATRÁS, a linha da cor do time corta reto por cima da gosma e fica feia (foi
   visto em campo).

Se a torre precisar de origem de tiro, adicionar um `Marker2D` chamado `Tiro1`
em `torre1/Nivel<N>` — sem ele o tiro nasce no centro da célula. Ver
`docs/TAREFA_projetil_slime_base.md`.

## 10. Conferir rodando, headless

```
"$G" --headless --path . --import
"$G" --headless --path . --script res://tools/<check>.gd
```

O check tem que provar três coisas: a cena instancia, a contagem de quadros e o
tamanho batem, e **depois de `TowerOutline.apply` só o corpo tem `material`**.
Modelo pronto no fim de `docs/notas/torres__slime_base_n1.md`.

## 11. Como ele trabalha

- **Resposta curta.** 3-5 linhas.
- Fala o **TIPO** da torre (base/elite/alcance/especial), nunca nome de sabor.
- **Não rodar o jogo.** Quem testa é ele. Headless pode.
- **Uma peça por vez.**
- **Só o que foi pedido.** Ajuste num eixo não autoriza mexer no outro.
- **Mandar imagem sempre**, lado a lado — ele julga por comparação. E mandar
  DE VERDADE: montar a imagem e esquecer de enviar já aconteceu.
- Quando algo estiver errado, **medir** em vez de achar. Quase todo desacordo
  desta conversa virou número e o número resolveu.
