"""Gera as 3 folhas de andar do Líder (6 quadros de 40x40) e troca as do jogo.
Guarda antes o que estiver lá em ../../../backups/lider-andar-esqueleto-2026-09-30/."""
import os, shutil, sys
from PIL import Image
sys.path.insert(0, ".")
from andar import quadros, FRENTE, COSTAS
from andar_lado import quadros as quadros_lado

D = "../../tilesets/enemys/Religiosos_4_chars/Lider/pixellab_lider/"
BACKUP = "../../../backups/lider-andar-esqueleto-2026-09-30/"
os.makedirs(BACKUP, exist_ok=True)
for face, fr in (("front", quadros(FRENTE)), ("back", quadros(COSTAS)), ("left", quadros_lado())):
    alvo = D + "Lider1_Walk_%s-Sheet.png" % face
    if not os.path.exists(BACKUP + os.path.basename(alvo)):
        shutil.copy(alvo, BACKUP)
    folha = Image.new("RGBA", (40 * 6, 40), (0, 0, 0, 0))
    for i, f in enumerate(fr):
        assert f.size == (40, 40)
        folha.alpha_composite(f, (40 * i, 0))
    folha.save(alvo)
    folha.save("andar_lider_%s.png" % face)
    print(face, "ok", folha.size, "topo:", [f.getbbox()[1] for f in fr])
