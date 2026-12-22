from collections import Counter
import math
from colorsys import rgb_to_hsv
from pathlib import Path
from PIL import Image, ImageFilter
import re

PROJECT = Path(__file__).resolve().parents[2]
SOURCE = PROJECT.parent / 'backups/pulpitos-pre-paleta-mestra-v1-2026-09-24'
PALETTE = PROJECT / 'paletas/arcane_feint_master.gpl'
OUT = PROJECT / 'work/paleta-mestra-v2-torres-2026-09-24'


def parse_gpl(path):
    ramps = {}
    current = None
    for line in path.read_text().splitlines():
        if line.startswith('# '):
            label = line[2:].strip()
            if label.startswith(('NOITE', 'AZUL', 'VERMELHO', 'DOURADO', 'ROXO', 'VERDE', 'MADEIRA', 'PEDRA', 'PELE', 'ANIL', 'FOGO')):
                current = label.split('—')[0].strip().lower().replace(' / ', '_').replace(' ', '_').replace('/', '_')
                ramps[current] = []
            continue
        m = re.match(r'\s*(\d+)\s+(\d+)\s+(\d+)\s+(\S+)', line)
        if m and current:
            rgb = tuple(map(int, m.groups()[:3]))
            ramps[current].append(rgb + (255,))
    return ramps

RAMPS = parse_gpl(PALETTE)
assert len(RAMPS) == 11 and sum(map(len, RAMPS.values())) == 55, RAMPS.keys()
# For this warm wooden religious tower, use the royal-blue Anil ramp for its blue fabric.
# Keep cyan reserved for notably cyan source pixels; preserve the other established material ramps.
TARGET = {
    'noite_tinta': [RAMPS['noite_tinta'][0], RAMPS['noite_tinta'][2], RAMPS['noite_tinta'][3]],
    'azul': [RAMPS['azul'][1], RAMPS['azul'][2], RAMPS['azul'][3]],
    'anil': [RAMPS['anil'][0], RAMPS['anil'][1], RAMPS['anil'][2], RAMPS['anil'][3], RAMPS['anil'][4]],
    'vermelho': [RAMPS['vermelho'][1], RAMPS['vermelho'][2], RAMPS['vermelho'][3]],
    'fogo': [RAMPS['fogo'][0], RAMPS['fogo'][1], RAMPS['fogo'][2], RAMPS['fogo'][3], RAMPS['fogo'][4]],
    'dourado': [RAMPS['dourado'][1], RAMPS['dourado'][2], RAMPS['dourado'][3]],
    'madeira': [RAMPS['madeira'][0], RAMPS['madeira'][1], RAMPS['madeira'][2], RAMPS['madeira'][3]],
    'pedra': [RAMPS['pedra_metal_frio'][1], RAMPS['pedra_metal_frio'][2], RAMPS['pedra_metal_frio'][3]],
    'pele': [RAMPS['pele'][1], RAMPS['pele'][2], RAMPS['pele'][3]],
    'verde': [RAMPS['verde'][1], RAMPS['verde'][2]],
}


def classify(rgb):
    r, g, b = (c / 255 for c in rgb)
    h, s, v = rgb_to_hsv(r, g, b)
    if s < .15:
        return 'noite_tinta' if v < .16 else 'pedra'
    if .52 <= h < .77:
        return 'anil'
    if .46 <= h < .52:
        return 'azul'
    if h >= .94 or h < .018:
        if v > .75 and s > .82:
            return 'vermelho'
        if v > .62:
            return 'pele'
        return 'madeira'
    if h < .075:
        if v > .72 and s > .72:
            return 'fogo'
        if v > .68 and s < .66:
            return 'pele'
        return 'madeira'
    if h < .105:
        if v > .58:
            return 'dourado'
        return 'madeira'
    if .105 <= h < .19 and s >= .28:
        return 'dourado'
    if .19 <= h < .42 and s > .3:
        return 'verde'
    return 'madeira'


def nearest(rgb, swatches):
    # Perceptual-ish weighted RGB distance gives luminance edges more stability than plain Euclidean.
    r, g, b = rgb
    return min(swatches, key=lambda c: 2*(r-c[0])**2 + 4*(g-c[1])**2 + 3*(b-c[2])**2)

summary = []
for level in range(1, 4):
    im = Image.open(SOURCE / f'nivel{level}.png').convert('RGBA')
    original_size = im.size
    # Remove isolated color noise from the original while preserving alpha and silhouette.
    rgb = im.convert('RGB')
    median = rgb.filter(ImageFilter.MedianFilter(size=5))
    opaque_interior = im.getchannel('A').filter(ImageFilter.MinFilter(size=5))
    source_pixels = list(im.getdata())
    median_pixels = list(median.getdata())
    interior_pixels = list(opaque_interior.getdata())
    cache = {}
    out_counts = Counter()
    pixels = []
    for (r, g, b, a), median_rgb, interior in zip(source_pixels, median_pixels, interior_pixels):
        if a == 0:
            pixels.append((r,g,b,0))
            continue
        key = (r,g,b)
        luminance = (0.2126*r + 0.7152*g + 0.0722*b) / 255.0
        stable = median_rgb if interior == 255 and luminance >= 0.16 else key
        if key not in cache:
            ramp = classify(stable)
            cache[key] = nearest(stable, TARGET[ramp])
        cr,cg,cb,_ = cache[key]
        pixels.append((cr,cg,cb,a))
        out_counts[(cr,cg,cb,a)] += 1
    # Remove only isolated low-contrast speckles; protect hard edges and bright accents.
    width, height = im.size
    alpha = [px[3] for px in source_pixels]
    cleaned = pixels.copy()
    for y in range(1, height - 1):
        row = y * width
        for x in range(1, width - 1):
            idx = row + x
            if alpha[idx] != 255:
                continue
            nidx = [idx-width-1, idx-width, idx-width+1, idx-1, idx+1, idx+width-1, idx+width, idx+width+1]
            if any(alpha[n] != 255 for n in nidx):
                continue
            neighbors = Counter(pixels[n][:3] for n in nidx)
            center = pixels[idx][:3]
            if neighbors[center] <= 2:
                mode, votes = neighbors.most_common(1)[0]
                distance = math.sqrt(sum((a-b)**2 for a,b in zip(center, mode)))
                if votes >= 6 and distance <= 85:
                    cleaned[idx] = (*mode, pixels[idx][3])
    im.putdata(cleaned)
    assert im.size == original_size
    path = OUT / f'nivel{level}-v2.png'
    im.save(path, optimize=True)
    assert Image.open(path).size == original_size
    summary.append((level, original_size, len(out_counts), len(cache), path.stat().st_size))
    print(f'N{level}: {original_size[0]}x{original_size[1]}, cores de saída {len(out_counts)}, cores-fonte mapeadas {len(cache)}, arquivo {path.stat().st_size} bytes')
print('Rampas GPL:', ', '.join(f'{k}={len(v)}' for k,v in RAMPS.items()))
