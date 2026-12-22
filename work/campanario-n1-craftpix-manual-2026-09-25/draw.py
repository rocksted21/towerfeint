"""Draw one Campanario N1 sprite directly on its 32x48 pixel grid."""

from pathlib import Path
from PIL import Image, ImageDraw


ROOT = Path(__file__).resolve().parent
OUT = ROOT / "campanario_n1_32x48.png"

# Exact colors from paletas/PALETA_MESTRA.md, v2.
INK = "#0E0716"
NIGHT = "#1E1730"
WOOD_D = "#291A18"
WOOD_S = "#573625"
WOOD = "#89563A"
WOOD_L = "#BB804B"
STONE_D = "#272835"
STONE_S = "#4D5363"
STONE = "#81889B"
STONE_L = "#BEC5D1"
STONE_H = "#EDF1F5"
GOLD_D = "#563819"
GOLD_S = "#9C642B"
GOLD = "#FFD36B"
GOLD_L = "#FFE39A"
SKIN_D = "#96554C"
SKIN = "#D48B6E"
SKIN_L = "#F0B792"

im = Image.new("RGBA", (32, 48), (0, 0, 0, 0))
d = ImageDraw.Draw(im)

def box(x0, y0, x1, y1, color):
    d.rectangle((x0, y0, x1, y1), fill=color)

def poly(points, color):
    d.polygon(points, fill=color)


# Low, broad plinth: visual footprint fills almost the full 32 px width.
poly([(2, 41), (5, 38), (27, 38), (30, 41), (29, 45), (25, 47), (7, 47), (3, 45)], INK)
poly([(3, 41), (6, 39), (26, 39), (29, 41), (28, 44), (25, 46), (7, 46), (4, 44)], STONE_S)
box(6, 40, 25, 42, STONE)
box(6, 40, 23, 40, STONE_L)
box(8, 44, 23, 45, STONE_D)
box(9, 43, 13, 43, STONE_L)
box(22, 43, 25, 43, STONE_L)

# Open, dark bell chamber; it stays open so the gold bell remains readable.
poly([(7, 13), (10, 9), (22, 9), (25, 13), (25, 39), (7, 39)], INK)
box(9, 17, 23, 37, NIGHT)
box(10, 18, 22, 36, WOOD_D)
box(11, 18, 21, 33, INK)

# Two narrow stone pillars. Craftpix-style 1 px edges and stepped highlights.
box(2, 14, 6, 39, INK)
box(3, 15, 5, 38, STONE)
box(3, 16, 3, 37, STONE_L)
box(5, 18, 5, 36, STONE_S)
box(3, 24, 5, 24, STONE_S)
box(3, 32, 5, 32, STONE_S)
box(25, 14, 29, 39, INK)
box(26, 15, 28, 38, STONE)
box(26, 16, 26, 36, STONE_L)
box(28, 18, 28, 37, STONE_S)
box(26, 24, 28, 24, STONE_S)
box(26, 32, 28, 32, STONE_S)

# Small roof of the bell tower, no church nave or second facade.
poly([(1, 14), (4, 11), (9, 6), (13, 4), (19, 4), (23, 6), (28, 11), (30, 14),
      (29, 16), (3, 16)], INK)
poly([(3, 13), (10, 6), (14, 5), (19, 5), (27, 13), (27, 14), (4, 14)], WOOD_S)
poly([(5, 12), (11, 6), (16, 5), (21, 7), (26, 12), (24, 12), (19, 8),
      (14, 7), (8, 12)], WOOD)
box(10, 7, 13, 7, WOOD_L)
box(7, 11, 10, 11, WOOD_L)
box(20, 8, 22, 8, WOOD_D)
box(24, 12, 27, 13, WOOD_D)
box(4, 14, 27, 15, STONE_S)
box(5, 14, 24, 14, STONE_L)

# One large bell, offset to the right to leave the monk fully visible.
box(20, 15, 21, 17, GOLD_S)
box(19, 17, 22, 18, GOLD_D)
box(18, 19, 23, 19, GOLD_S)
poly([(18, 19), (23, 19), (24, 25), (26, 28), (26, 30), (17, 30), (17, 28),
      (18, 25)], GOLD_D)
poly([(19, 20), (22, 20), (23, 26), (25, 28), (25, 29), (18, 29), (18, 28),
      (19, 26)], GOLD_S)
box(20, 20, 21, 26, GOLD)
box(19, 22, 19, 25, GOLD_L)
box(21, 27, 23, 28, GOLD)
box(17, 29, 26, 30, INK)
box(18, 29, 25, 29, GOLD)
box(21, 31, 22, 32, GOLD_S)
box(19, 33, 19, 38, GOLD_S)  # bell rope
box(19, 33, 19, 35, GOLD_L)

# Foreground monk: about 15 x 25 px, matching the actual Craftpix Monk1 frame.
# Hood and face.
poly([(8, 20), (14, 20), (17, 23), (18, 27), (17, 30), (6, 30), (5, 27),
      (6, 23)], INK)
poly([(8, 21), (14, 21), (16, 23), (17, 27), (15, 29), (8, 29), (6, 27),
      (7, 23)], WOOD_S)
box(9, 21, 13, 21, WOOD)
box(8, 22, 14, 22, WOOD)
box(7, 24, 7, 27, WOOD)
box(15, 24, 16, 27, WOOD_D)
box(9, 24, 14, 27, SKIN)
box(10, 24, 13, 24, SKIN_L)
box(10, 25, 10, 25, INK)
box(13, 25, 13, 25, INK)
box(11, 27, 12, 27, SKIN_D)
box(8, 27, 9, 28, WOOD_D)
box(14, 27, 15, 28, WOOD_D)

# Robe silhouette, sleeves, hands and feet.
poly([(8, 29), (15, 29), (18, 32), (19, 39), (17, 44), (5, 44), (4, 40),
      (5, 33)], INK)
poly([(8, 30), (15, 30), (17, 33), (18, 39), (16, 43), (6, 43), (5, 40),
      (6, 33)], WOOD_S)
box(9, 31, 14, 40, WOOD)
box(10, 32, 12, 39, WOOD_L)
box(7, 32, 8, 39, WOOD_D)
box(15, 32, 16, 40, WOOD_D)
box(5, 34, 6, 38, WOOD)
box(17, 34, 18, 38, WOOD)
box(5, 38, 6, 39, SKIN)
box(17, 38, 18, 39, SKIN)
box(10, 35, 13, 35, GOLD_S)  # rope belt
box(11, 35, 11, 37, GOLD)
box(8, 43, 10, 44, WOOD_D)
box(13, 43, 15, 44, WOOD_D)
box(8, 44, 10, 44, INK)
box(13, 44, 15, 44, INK)

# Trim only on stone side, avoiding busy interior details.
box(3, 38, 5, 39, STONE_D)
box(26, 38, 28, 39, STONE_D)

ROOT.mkdir(parents=True, exist_ok=True)
im.save(OUT)
im.resize((320, 480), Image.Resampling.NEAREST).save(ROOT / "preview_10x.png")
print(OUT, im.size, "colors", len({p for p in im.getdata() if p[3]}))
