# Notas de `scripts/ui/debug/font_cache_probe.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
font_cache_probe.gd — quanto a FONTE já rasterizou (2026-09-11).
```

─── POR QUE EXISTE ───
A TextureAudit varre a CENA e soma as Texture2D que os nós seguram. Atlas
de glifo não está lá: ele é um RID dentro do TextServer, não é Resource e
não é filho de ninguém. Por isso, na investigação do degrau de ~50–60 MB
depois da tela herói-vs-herói, o painel mostrava `Δres = 0` e a
TextureAudit parada em ~21 MB enquanto `static` e `tex` subiam juntos.

Esta sonda fecha esse buraco. A linha FONTE da MemProbe mostra:

  * `corpos` — quantos `(corpo, contorno)` a fonte do jogo já rasterizou.
    Uma tela parada fica em meia dúzia. Se esse número SOBE sozinho no meio
    da partida, tem corpo de fonte animado em algum `_draw`.
  * `atlas` — quantas páginas de textura esses corpos abriram.
  * `MB` — os bytes reais dessas páginas.

─── O FREIO ───
Medir os bytes obriga a copiar cada página (`get_texture_image` devolve uma
Image nova). A conta pesada só roda quando o número de páginas muda E se
passaram 2 s da última — senão, com o bug ainda no lugar, a sonda copiaria
50 MB sessenta vezes por segundo e viraria ela própria o problema que
tenta medir.

`corpos` e `atlas` são baratos (só percorrem a lista de cache) e por isso
saem em toda amostra, inclusive dentro da janela de RASTRO GPU.
