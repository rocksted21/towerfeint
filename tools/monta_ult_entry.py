"""Monta as 3 folhas da ENTRADA TRIUNFAL do ULT (salto, pouso, golpe) de um herói.

Cada animação vem do PixelLab (v3, west) como pasta de quadros 0.png, 1.png...
em telas de tamanhos diferentes (68x68, 56x68, 68x72...). Aqui cada quadro é
colado numa célula quadrada do MESMO tamanho da folha do herói em jogo, com o
PÉ alinhado ao do quadro 0 da linha lateral (linha 2) da folha de referência
(o idle do herói). Assim a escala e o chão batem com o corpo-cena.

uso (de dentro de new-game-project/):
  python3 tools/monta_ult_entry.py --ref <idle.png> --cell 68 --out <pasta> --prefix infernal \
      --jump <pasta_salto> --jump-frames 0-7 \
      --land <pasta_pouso> --land-frames 1-8 \
      --cast <pasta_golpe> [--cast-frames 0-12] [--gif <previa.gif>]

Saída: <out>/<prefix>_ult_jump.png, _ult_land.png, _ult_cast.png (1 linha cada).
O alinhamento usa o quadro EM PÉ de cada animação: salto = 1º, pouso = último,
golpe = 1º (o quadro de referência do PixelLab). Ver docs/notas/heroes__hero_ult_entry.md.
"""
import argparse
import glob
import os

from PIL import Image

SIDE_ROW = 2


def frames_in(folder):
    paths = glob.glob(os.path.join(folder, "*.png"))
    paths.sort(key=lambda p: int(os.path.splitext(os.path.basename(p))[0]))
    return [Image.open(p).convert("RGBA") for p in paths]


def pick(frames, spec):
    if not spec:
        return frames
    a, b = spec.split("-")
    return frames[int(a):int(b) + 1]


def foot(im):
    """(centro x, base y) do recorte opaco — o pé do boneco em pé."""
    box = im.getchannel("A").point(lambda v: 255 if v > 24 else 0).getbbox()
    if box is None:
        return im.width / 2.0, float(im.height)
    return (box[0] + box[2]) / 2.0, float(box[3])


def ref_foot(ref_path, cell):
    sheet = Image.open(ref_path).convert("RGBA")
    rows = max(sheet.height // cell, 1)
    row = SIDE_ROW if rows > SIDE_ROW else 0
    return foot(sheet.crop((0, row * cell, cell, (row + 1) * cell)))


def place(tile, im, dx, dy):
    """Cola `im` em `tile` deslocado (dx, dy), cortando o que sobra fora da célula."""
    sx, sy = max(0, -dx), max(0, -dy)
    tx, ty = max(0, dx), max(0, dy)
    w = min(im.width - sx, tile.width - tx)
    h = min(im.height - sy, tile.height - ty)
    if w > 0 and h > 0:
        tile.alpha_composite(im.crop((sx, sy, sx + w, sy + h)), (tx, ty))


def build(frames, standing, target, cell):
    sx, sy = foot(standing)
    dx = int(round(target[0] - sx))
    dy = int(round(target[1] - sy))
    out = Image.new("RGBA", (cell * len(frames), cell), (0, 0, 0, 0))
    lost = 0
    for i, im in enumerate(frames):
        tile = Image.new("RGBA", (cell, cell), (0, 0, 0, 0))
        place(tile, im, dx, dy)
        total = sum(1 for a in im.getchannel("A").getdata() if a > 24)
        kept = sum(1 for a in tile.getchannel("A").getdata() if a > 24)
        lost = max(lost, total - kept)
        out.alpha_composite(tile, (i * cell, 0))
    return out, (dx, dy), lost


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--ref", required=True)
    ap.add_argument("--cell", type=int, required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--prefix", required=True)
    ap.add_argument("--jump", required=True)
    ap.add_argument("--jump-frames", default="0-6")
    ap.add_argument("--land", required=True)
    ap.add_argument("--land-frames", default="1-8")
    ap.add_argument("--cast", required=True)
    ap.add_argument("--cast-frames", default="")
    ap.add_argument("--gif", default="")
    args = ap.parse_args()

    target = ref_foot(args.ref, args.cell)
    jump_all, land_all, cast_all = frames_in(args.jump), frames_in(args.land), frames_in(args.cast)
    parts = {
        "jump": (pick(jump_all, args.jump_frames), jump_all[0]),
        "land": (pick(land_all, args.land_frames), land_all[-1]),
        "cast": (pick(cast_all, args.cast_frames), cast_all[0]),
    }
    os.makedirs(args.out, exist_ok=True)
    sheets = {}
    for key, (frames, standing) in parts.items():
        sheet, offset, lost = build(frames, standing, target, args.cell)
        path = os.path.join(args.out, "%s_ult_%s.png" % (args.prefix, key))
        sheet.save(path)
        sheets[key] = sheet
        warn = "  << CORTOU %d px" % lost if lost > 6 else ""
        print("%s: %d quadros, desvio %s%s -> %s" % (key, len(frames), offset, warn, path))
    if args.gif:
        preview(sheets, args.cell, args.gif)


def preview(sheets, cell, path):
    """Prévia fora do jogo: salto em arco, pouso e golpe, em 4x."""
    scale, pad, lift = 4, 8, 22
    frames, durations = [], []
    seq = [("jump", 70), ("land", 80), ("cast", 90)]
    for key, ms in seq:
        sheet = sheets[key]
        count = sheet.width // cell
        for i in range(count):
            canvas = Image.new("RGBA", (cell + pad * 2, cell + pad * 2 + lift), (58, 62, 72, 255))
            up = 0
            if key == "jump" and count > 1:
                u = i / float(count - 1)
                up = int(lift * min(1.0, u * 1.6))
            tile = sheet.crop((i * cell, 0, (i + 1) * cell, cell))
            canvas.alpha_composite(tile, (pad, pad + lift - up))
            frames.append(canvas.resize((canvas.width * scale, canvas.height * scale), Image.NEAREST))
            durations.append(ms)
    durations[-1] = 700
    frames[0].save(path, save_all=True, append_images=frames[1:], duration=durations, loop=0, disposal=2)
    print("prévia -> %s" % path)


if __name__ == "__main__":
    main()
