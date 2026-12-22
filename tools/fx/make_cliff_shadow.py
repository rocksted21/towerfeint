#!/usr/bin/env python3
"""Gera os decalques de "sombra de contato" da base do cliff (lane do Infernal / Zarak).

Sao PNGs estaticos: NAO reagem a luz, nao tem occluder, nao ligam pro flip do lado P2.
Ideia: colar a borda de cima do decalque na costura onde a face do cliff encontra o
chao da lane. Preto quase solido nessa costura, dissipando pra frente (pra baixo na
tela) ate alpha 0 dentro da lane iluminada.

Pixel-art de proposito: alpha quantizado em faixas + dither Bayer 4x4, ondulacao
periodica na largura pra emendar sem costura (tileable em X).

Saida: FX/cliff_shadow_strip.png (principal) e FX/cliff_shadow_strip_soft.png (mais fraco).
Roda: python3 tools/fx/make_cliff_shadow.py
"""
import math
import os
import struct
import zlib

OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "..", "FX")

W = 96          # 6 tiles de 16px, tileable em X
H = 28          # sobra pra dissipar dos DOIS lados sem cortar seco
PERIODS = 3     # ondas de ruido na largura (inteiro -> emenda perfeita)
WOBBLE = 1.5    # amplitude da ondulacao da borda, em px
BANDS = 8       # faixas de alpha (look pixelado)
TOP_FADE = 5    # px de sobe-alpha no topo (sem linha dura de contato)
PEAK_AT = 0.30  # onde fica o mais escuro (0=topo, 1=base do decalque)

BAYER4 = [
    [0, 8, 2, 10],
    [12, 4, 14, 6],
    [3, 11, 1, 9],
    [15, 7, 13, 5],
]


def _profile(y, edge, peak_alpha):
    """Alpha continuo 0..peak ao longo da altura: sobe suave no topo, pico em
    PEAK_AT, cai suave ate 0 na base. Sem linha dura de contato."""
    yy = y - edge
    if yy <= 0.0:
        return 0.0
    peak_y = PEAK_AT * (H - 1)
    if yy < peak_y:
        # sobe: 0 -> 1 em ease-in-out ao longo do topo
        t = max(0.0, min(1.0, yy / max(1.0, peak_y)))
        ramp = t * t * (3.0 - 2.0 * t)          # smoothstep
        # ainda mais mole nos primeiros TOP_FADE px
        if yy < TOP_FADE:
            ramp *= yy / TOP_FADE
        return ramp * peak_alpha
    # cai: 1 -> 0 em ease-out ate a base
    t = max(0.0, min(1.0, (yy - peak_y) / max(1.0, (H - 1) - peak_y)))
    return ((1.0 - t) ** 2.4) * peak_alpha


def build(peak_alpha, _unused=0):
    px = bytearray(W * H * 4)
    for x in range(W):
        phase = (x / W) * PERIODS * 2.0 * math.pi
        edge = WOBBLE * (0.6 * math.sin(phase) + 0.4 * math.sin(phase * 2.0 + 1.3))
        for y in range(H):
            a = _profile(y, edge, peak_alpha)
            # quantiza em faixas + dither Bayer (look pixelado, sem banding liso)
            lvl = a / 255.0 * BANDS
            base = math.floor(lvl)
            frac = lvl - base
            if frac * 16.0 > BAYER4[y % 4][x % 4]:
                base += 1
            a_q = int(round(min(BANDS, base) / BANDS * 255))
            i = (y * W + x) * 4
            px[i + 3] = a_q               # RGB fica preto (0,0,0)
    return bytes(px)


def write_png(path, rgba, w, h):
    def chunk(tag, data):
        return (struct.pack(">I", len(data)) + tag + data
                + struct.pack(">I", zlib.crc32(tag + data) & 0xFFFFFFFF))
    raw = bytearray()
    for y in range(h):
        raw.append(0)
        raw.extend(rgba[y * w * 4:(y + 1) * w * 4])
    png = (b"\x89PNG\r\n\x1a\n"
           + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 6, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
           + chunk(b"IEND", b""))
    with open(path, "wb") as f:
        f.write(png)
    print("ok", os.path.relpath(path))


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    write_png(os.path.join(OUT_DIR, "cliff_shadow_strip.png"),
              build(peak_alpha=150), W, H)
    write_png(os.path.join(OUT_DIR, "cliff_shadow_strip_soft.png"),
              build(peak_alpha=100), W, H)
    # lane do Vampire (node BLOCOS, fonte id 2, atlas 1,11) -- so o soft
    write_png(os.path.join(OUT_DIR, "cliff_shadow_strip_vampire_soft.png"),
              build(peak_alpha=100), W, H)


if __name__ == "__main__":
    main()
