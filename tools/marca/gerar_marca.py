#!/usr/bin/env python3
"""Gera os arquivos da marca BAIT GAMES a partir do bitmap oficial.

    python3 tools/marca/gerar_marca.py

Saída em marca/. Tudo é escala inteira do bitmap 16x16 — nunca redimensione
um PNG destes em editor com suavização, gere de novo aqui.
Spec e regras de uso: docs/GAMEDESIGN_marca.md
"""
import zlib, struct, os

ISCA  = (0x2E,0xE6,0xC4)   # verde-agua: a casca da isca
POLPA = (0xFF,0x3D,0x7F)   # rosa: o que a mordida revela
FUNDO = (0x0E,0x15,0x20)   # noite
OSSO  = (0xDF,0xF2,0xFF)

CORES = {"1":ISCA, "2":POLPA, "3":OSSO}

ICONE = [
    "................",
    ".....11111......",
    "...111111222....",
    "..11111122222...",
    "..111111222...2.",
    ".111111222......",
    ".111111222......",
    ".111111222......",
    ".111111222......",
    ".111111222......",
    "..111111222.....",
    "..11111122222.2.",
    "...111111222....",
    ".....11111......",
    "................",
    "................"
]

FONTE = {'B': ['111111..', '1111111.', '11....11', '11....11', '1111111.', '1111111.', '11....11', '11....11', '1111111.', '111111..'], 'A': ['..1111..', '.111111.', '11....11', '11....11', '11111111', '11111111', '11....11', '11....11', '11....11', '11....11'], 'I': ['11111111', '11111111', '...11...', '...11...', '...11...', '...11...', '...11...', '...11...', '11111111', '11111111'], 'T': ['11111111', '11111111', '...11...', '...11...', '...11...', '...11...', '...11...', '...11...', '...11...', '...11...'], 'G': ['..111111', '.1111111', '11......', '11......', '11..1111', '11..1111', '11....11', '11....11', '.1111111', '..11111.'], 'M': ['11....11', '111..111', '11111111', '11.11.11', '11.11.11', '11....11', '11....11', '11....11', '11....11', '11....11'], 'E': ['11111111', '11111111', '11......', '11......', '111111..', '111111..', '11......', '11......', '11111111', '11111111'], 'S': ['.1111111', '11111111', '11......', '11......', '.111111.', '..111111', '......11', '......11', '11111111', '1111111.'], 'D': ['111111..', '1111111.', '11....11', '11....11', '11....11', '11....11', '11....11', '11....11', '1111111.', '111111..'], ' ': ['....', '....', '....', '....', '....', '....', '....', '....', '....', '....']}

def palavra(txt):
    linhas = [""]*10
    for i,ch in enumerate(txt):
        g = FONTE.get(ch, FONTE[" "])
        for r in range(10):
            gap = "" if (i==0 or ch==" " or txt[i-1]==" ") else ".."
            linhas[r] += gap + g[r]
    return linhas

def png(path, grade, escala, fundo=None, cor_unica=None, margem=0):
    h = len(grade)+margem*2
    w = max(len(l) for l in grade)+margem*2
    px = []
    for y in range(h):
        linha = []
        for x in range(w):
            gy, gx = y-margem, x-margem
            ch = "."
            if 0 <= gy < len(grade) and 0 <= gx < len(grade[gy]): ch = grade[gy][gx]
            if ch == ".":
                linha.append(fundo+(255,) if fundo else (0,0,0,0))
            else:
                linha.append((cor_unica or CORES[ch])+(255,))
        px.append(linha)
    raw = b""
    for linha in px:
        b = b""
        for c in linha: b += bytes(c)*escala
        raw += (b"\x00"+b)*escala
    def bloco(t,d): return struct.pack(">I",len(d))+t+d+struct.pack(">I",zlib.crc32(t+d)&0xffffffff)
    ihdr = struct.pack(">IIBBBBB", w*escala, h*escala, 8, 6, 0, 0, 0)
    open(path,"wb").write(b"\x89PNG\r\n\x1a\n"+bloco(b"IHDR",ihdr)+bloco(b"IDAT",zlib.compress(raw,9))+bloco(b"IEND",b""))
    print(" ", path, f"{w*escala}x{h*escala}")

def lockup(gap=4):
    p = palavra("BAIT GAMES")
    alto = max(len(ICONE), len(p))
    topo_p = (alto-len(p))//2
    larg_i = len(ICONE[0])
    linhas = []
    for y in range(alto):
        esq = ICONE[y] if y < len(ICONE) else "."*larg_i
        dir = p[y-topo_p] if 0 <= y-topo_p < len(p) else ""
        linhas.append(esq + "."*gap + dir)
    return linhas

def empilhado(gap=3):
    p = palavra("BAIT GAMES")
    larg = max(len(ICONE[0]), len(p[0]))
    def centra(l): 
        s = (larg-len(l))//2
        return "."*s + l + "."*(larg-len(l)-s)
    return [centra(l) for l in ICONE] + ["."*larg]*gap + [centra(l) for l in p]

IMPORT_TEMPLATE = """[remap]

importer="texture"
type="CompressedTexture2D"
path="res://.godot/imported/{nome}-{hash}.ctex"
metadata={{
"vram_texture": false
}}

[deps]

source_file="res://ui/logo/{nome}"
dest_files=["res://.godot/imported/{nome}-{hash}.ctex"]

[params]

compress/mode=0
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=0
compress/channel_pack=0
mipmaps/generate=false
mipmaps/limit=-1
roughness/mode=0
roughness/src_normal=""
process/fix_alpha_border=true
process/premult_alpha=false
process/normal_map_invert_y=false
process/hdr_as_srgb=false
process/hdr_clamp_exposure=false
process/size_limit=0
detect_3d/compress_to=1
"""

if __name__ == "__main__":
    d = os.path.join(os.path.dirname(__file__), "..", "..", "marca")
    os.makedirs(d, exist_ok=True)
    j = lambda n: os.path.join(d, n)
    print("marca/")
    png(j("icone_1024.png"), ICONE, 64, fundo=FUNDO)
    png(j("icone_512.png"),  ICONE, 32, fundo=FUNDO)
    png(j("icone_192.png"),  ICONE, 12, fundo=FUNDO)
    png(j("icone_alpha_512.png"), ICONE, 32)
    png(j("favicon_32.png"), ICONE, 2, fundo=FUNDO)
    png(j("favicon_16.png"), ICONE, 1, fundo=FUNDO)
    png(j("icone_mono_512.png"), ICONE, 32, cor_unica=OSSO)
    png(j("lockup_h.png"), lockup(), 16)
    png(j("lockup_h_fundo.png"), lockup(), 16, fundo=FUNDO, margem=3)
    png(j("lockup_v.png"), empilhado(), 16)
    png(j("wordmark.png"), palavra("BAIT GAMES"), 16)

    # --- dentro do jogo: o selo que a tela de titulo usa (StudioMark) ---
    ui = os.path.join(os.path.dirname(__file__), "..", "..", "ui", "logo")
    os.makedirs(ui, exist_ok=True)
    print("ui/logo/")
    png(os.path.join(ui, "bait_games_lockup.png"), lockup(), 1)
    png(os.path.join(ui, "bait_games_icon_16.png"), ICONE, 1)
    for nome in ("bait_games_lockup.png", "bait_games_icon_16.png"):
        imp = os.path.join(ui, nome + ".import")
        if os.path.exists(imp):
            continue
        import hashlib
        h = hashlib.md5(("res://ui/logo/" + nome).encode()).hexdigest()
        open(imp, "w").write(IMPORT_TEMPLATE.format(nome=nome, hash=h))
        print("  ", imp, "(novo)")

