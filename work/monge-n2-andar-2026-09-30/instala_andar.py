"""Baixa os andares por esqueleto e troca as folhas Monge<N>_Walk_<face>-Sheet.png."""
import io, sys, urllib.request
from PIL import Image
D = "../../tilesets/enemys/Religiosos_4_chars/Monks/pixellab_monge/"
JOBS = {  # (nível, face): (job, espelhar de volta)
    (2, "back"): ("5c03e08b-2a23-4f6d-8332-618940e87101", False),
    (2, "left"): ("c5212f96-8f50-42f0-b234-d676fcd3de7b", True),
    (3, "front"): ("57c5de90-b247-4272-8b87-be3608563612", False),
    (3, "back"): ("6fc686ab-e6df-4c1e-b763-68632d2560e7", False),
    (3, "left"): ("67c6030f-c4db-4c13-9981-85a62b280379", True),
}
pedidos = sys.argv[1:] or ["%d_%s" % k for k in JOBS]
for chave in pedidos:
    n, face = chave.split("_"); n = int(n)
    job, espelha = JOBS[(n, face)]
    fr = []
    for i in range(6):
        d = urllib.request.urlopen(urllib.request.Request("https://api.pixellab.ai/mcp/images/%s/download?index=%d" % (job, i), headers={"User-Agent": "Mozilla/5.0"}), timeout=60).read()
        im = Image.open(io.BytesIO(d)).convert("RGBA")
        fr.append(im.transpose(Image.FLIP_LEFT_RIGHT) if espelha else im)
    L = Image.open(D + "Monge%d_Walk_%s-Sheet.png" % (n, face)).height
    assert fr[0].size == (L, L), (chave, fr[0].size, L)
    s = Image.new("RGBA", (L * 6, L), (0, 0, 0, 0))
    for i, f in enumerate(fr): s.alpha_composite(f, (i * L, 0))
    s.save(D + "Monge%d_Walk_%s-Sheet.png" % (n, face))
    s.save("andar_n%d_%s.png" % (n, face))
    print(chave, "ok, topo da cabeça:", [f.getbbox()[1] for f in fr])
