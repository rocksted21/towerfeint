"""Baixa os andares do Lider por esqueleto (ritmo CraftPix) e troca Lider1_Walk_<face>-Sheet.png.
Uso: python3 instala_andar.py [--instalar] [front back left]. Sem --instalar só baixa pra cá e mede."""
import io, os, shutil, sys, urllib.request
from PIL import Image
AQUI = os.path.dirname(os.path.abspath(__file__))
D = os.path.join(AQUI, "../../tilesets/enemys/Religiosos_4_chars/Lider/pixellab_lider/")
BACKUP = os.path.join(AQUI, "../../../backups/lider-antes-2026-09-30/")
JOBS = {  # face: (job, espelhar de volta)  - o lado foi gerado olhando pra direita
    "front": ("d625c62f-1194-41f8-b418-50538d32957c", False),
    "back": ("130a76e0-c23d-493a-bd0b-e94840baf28e", False),
    "left": ("e2639cad-13c4-4976-b2dd-df9c37ea243d", True),
}
args = sys.argv[1:]; instalar = "--instalar" in args
pedidos = [a for a in args if a != "--instalar"] or list(JOBS)
for face in pedidos:
    job, espelha = JOBS[face]
    fr = []
    for i in range(6):
        d = urllib.request.urlopen(urllib.request.Request("https://api.pixellab.ai/mcp/images/%s/download?index=%d" % (job, i), headers={"User-Agent": "Mozilla/5.0"}), timeout=60).read()
        im = Image.open(io.BytesIO(d)).convert("RGBA")
        fr.append(im.transpose(Image.FLIP_LEFT_RIGHT) if espelha else im)
    alvo = D + "Lider1_Walk_%s-Sheet.png" % face
    L = Image.open(alvo).height
    assert fr[0].size == (L, L), (face, fr[0].size, L)
    s = Image.new("RGBA", (L * 6, L), (0, 0, 0, 0))
    for i, f in enumerate(fr): s.alpha_composite(f, (i * L, 0))
    s.save(os.path.join(AQUI, "andar_lider_%s.png" % face))
    print(face, "topo da cabeça:", [f.getbbox()[1] for f in fr], "pé:", [f.getbbox()[3] for f in fr])
    if instalar:
        os.makedirs(BACKUP, exist_ok=True)
        if not os.path.exists(BACKUP + os.path.basename(alvo)): shutil.copy(alvo, BACKUP)
        s.save(alvo); print("  instalado em", alvo)
