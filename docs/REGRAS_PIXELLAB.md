# REGRAS DE CRIAÇÃO NO PIXELLAB — ler ANTES de gastar qualquer geração

Os créditos são do usuário. Cada regra aqui nasceu de geração jogada fora.

## 1. Nada é gerado sem o OK dele

Antes de qualquer `create_*`, `animate_*` ou `edit_*`: dizer em 1-2 linhas O QUE
vai ser gerado, em QUE TAMANHO (e de onde saiu a medida) e QUANTO custa. Esperar
o "sim". "Pode fazer" vale só pro que foi descrito — mudou o plano, pergunta de novo.

## 2. Imagem que já existe: achar a RESOLUÇÃO REAL antes de subir

**Erro de 2026-10-04 (~110 gerações no lixo):** o púlpito (alcance do Vossan) é
uma `base_v2.png` de 516×666 — pixel art AMPLIADA, com blocos irregulares. Foi
reduzida no chute (saiu torta) e depois subida em 256×256 e animada a 8
gerações por animação. Tudo descartado.

Antes de subir qualquer PNG pro PixelLab:

0. **Achar o ORIGINAL, não a cópia processada.** Nas torres em
   `tilesets/torres_recorte/<torre>/`, o original limpo fica em `base_preview/`;
   `base_pixelada/` é versão pixelizada (blocos tortos) — NÃO subir essa. Na
   dúvida, perguntar ao usuário qual arquivo é o original. Púlpito do Vossan:
   N1 = `tilesets/torres_recorte/Torre_Religiosos_Alcance_Nivel1/base_preview/base.png`;
   N2/N3 = `work/pulpito-revisao-niveis-2-3-2026-09-24/nivel2-fonte.png` e
   `nivel3-fonte.png` (fundo magenta #FF00FF a recortar). Procurar também em
   `work/<torre>-*` e `../backups/<torre>-*` antes de concluir que não existe.
1. Medir: qual é o tamanho em PIXEL DE ARTE dela? (as torres do jogo têm
   ~32-70 px; heróis cabem em célula 68). Imagem com centenas de px e blocos
   grandes = ampliada.
2. Ampliada → `unzoom_image` (0,1 geração), que acha a grade de pixels de
   verdade. **Nunca** `resize` na mão (NEAREST/BOX/LANCZOS) — a grade não bate e
   sai torto.
3. **Mostrar o resultado ao lado do print do jogo** e esperar o OK.
4. Só então `create_character_pro_flash` com `first_frame` no tamanho REAL.

## 3. Tela grande = caro e errado

Custo do `animate_character` v3 cresce com a tela: até 64 px = 1 por direção,
96-128 = 2, 256 = 8. **Torre ou herói em tela 256 é sinal de erro** — parar e
rever o tamanho. Nunca gerar grande pra encolher no jogo.

## 4. Testar 1 antes de soltar o lote

Uma animação/um nível primeiro, conferir (quadro intacto, tamanho, cara), mostrar.
Só depois soltar os outros níveis/direções. Nunca encher a fila de 10 jobs
de uma vez com uma receita que ainda não foi conferida.

## 5. Padrão dos heróis (Gorlas) — ver docs/notas/data__hero_avatar_art.md

`create_character` v3, tela 48, view high top-down, borda preta, chibi, enchendo
o quadro. Parado e andar SEMPRE em v3 8 quadros (molde/template redesenha o
boneco menor e borrado). Folha em célula 68, sem `--limpa`.

## 6. Padrão das torres — ver docs/GAMEDESIGN_torres.md §8.5

Parada 9 quadros a 6 fps, ataque 9 a 12 fps com golpe no 4; frente + cima + um
lado (o outro espelhado). Tamanho pela célula, não pelo "fica bonito".
