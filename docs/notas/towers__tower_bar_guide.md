# tower_bar_guide.gd — barra-guia no editor (2026-09-28)

Pedido: ver no editor onde a barra de vida da torre cai, pra padronizar a
posição da arte. Cada cena de torre (base, _Nivel2/_Nivel3 e skins) ganhou um
nó `BarraGuia` com este script. Só desenha no editor; no jogo se apaga no `_ready`.

- A barra real sai de `tower_health_layer.gd`: pé da torre (= RAIZ da cena) +
  `bar_offset` do `tuning/tower_assault_tuning.tres`. A cruz amarela é o pé.
- A arte fica fora do padrão porque o nó `torre1` (e o `Nivel1`) de cada cena
  tem deslocamento próprio (ex.: Infernal Alcance 15,16; Vampiro Alcance 16,-24;
  Banheira -32,0).
- Cenas _NivelN e skins nascem DENTRO do `torre1` da cena base, então o nó leva
  `torre1_offset` = posição do torre1 da base. Se mexer no torre1 da base,
  atualizar esse campo nas cenas de nível/skin dela.
- Backup antes da injeção: backups/barra-guia-2026-09-28/.
- Pra remover: apagar os nós `BarraGuia` (ou o script) — nada no jogo depende dele.
