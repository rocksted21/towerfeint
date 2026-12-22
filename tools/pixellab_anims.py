"""Lista as animações de um character PixelLab (nome, direção, anim_id, t) sem inundar o terminal.
uso: python3 tools/pixellab_anims.py <char_id>   (usa a API pública de download do MCP? não — lê get_character via curl não dá; este script só parseia um dump salvo)
Na prática: salvar a saída de get_character em /tmp/char.txt e rodar: python3 tools/pixellab_anims.py /tmp/char.txt"""
import re, sys
txt = open(sys.argv[1]).read()
cur = None
for line in txt.splitlines():
    m = re.match(r'\s{2}(\S.*?) — \d+ dir', line)
    if m: cur = m.group(1); continue
    m = re.match(r'\s{4}([a-z-]+): https://\S+/animations/([0-9a-f-]+)/[a-z-]+/0\.png\?t=(\d+)', line)
    if m and cur: print(cur, m.group(1), m.group(2), m.group(3))
