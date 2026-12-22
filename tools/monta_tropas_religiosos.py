#!/usr/bin/env python3
"""CLI: pack Religiosos_4_chars -> 4 cenas de tropa + folhas do avatar do herói.

    python3 tools/monta_tropas_religiosos.py

POR QUE ISTO EXISTE (2026-09-22, pedido do usuário: "quero criar um novo
exército/herói... os religiosos"):

O pack (tilesets/enemys/Religiosos_4_chars) veio em folhas de 32 px com UMA
direção por arquivo (Monks/Priest) ou 4 linhas por folha (Cultist/Leader), e
sem ataque nem morte. As cenas de tropa do jogo esperam o formato das outras
26 (ver scenes/Tropas/*/*.tscn): AnimatedSprite2D com
<anim>_<down|up|side>_lvl<1..3>, "side" olhando pra ESQUERDA (o time azul
espelha, ver TroopVisuals._should_flip_side_sprite). Montar isto na mão são
~150 AtlasTexture por cena, então é gerado.

Regras que este script chumba (mudar aqui, rodar de novo):
- Monge: Mon1k/Mon2k/Mon3k são os níveis 1/2/3 (Mon4k sobra pra skin).
- Monge: nível com folha em Monks/pixellab_monge (personagem novo, ver
  MONGE_NOVO) usa idle/walk/soco/soco gigante de lá; senão o Mon<k>k do pack
  com a REZA como ataque e morte. Padre ataca com
  making_spell e "morre" pregando (speech); Líder usa summon nos dois.
- Célula vazia da grade é pulada (o pack deixa o resto da folha em branco).
- O AVATAR DO HERÓI NÃO SAI MAIS DAQUI (2026-09-22): o Padre do pack foi
  substituído pelo ALTO SACERDOTE do PixelLab. build_hero_sheets() continua
  no arquivo mas só roda se chamada com --heroi, pra não sobrescrever a arte
  nova em scenes/herois/Religiosos/sprites/.
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
PACK = "res://tilesets/enemys/Religiosos_4_chars"
PACK_DIR = ROOT / "tilesets/enemys/Religiosos_4_chars"
MONKS = PACK + "/Monks/Monks_with_shadow"
FPS = 12.0
FACINGS = ["down", "up", "side"]


def _res_to_path(res: str) -> Path:
    return ROOT / res.replace("res://", "")


def _cell_empty(im: Image.Image, x: int, y: int, w: int, h: int) -> bool:
    return im.crop((x, y, x + w, y + h)).getbbox() is None


def grid(res: str, cw: int, ch: int, row: int | None = None) -> list[tuple[str, int, int, int, int]]:
    """Todos os quadros não vazios de uma folha (ou só de UMA linha dela)."""
    im = Image.open(_res_to_path(res)).convert("RGBA")
    cols = im.width // cw
    rows = im.height // ch
    frames = []
    for r in range(rows):
        if row is not None and r != row:
            continue
        for c in range(cols):
            if _cell_empty(im, c * cw, r * ch, cw, ch):
                continue
            frames.append((res, c * cw, r * ch, cw, ch))
    return frames


# --- as 4 tropas -------------------------------------------------------------
# Cada nível: {anim: {facing: [quadros]}}. Cultist/Leader: linha 0 = sul,
# 1 = leste, 2 = OESTE, 3 = norte (conferido olhando a folha).


# MONGE NOVO (2026-09-22, "esses monks não estão bons"): o nível 1 deixou de
# ser o Mon1k do pack e virou o personagem gerado do zero no PixelLab (v3,
# lineless + contorno amaciado por tools/amacia_contorno.py, character
# 2d90a157). Folhas em Monks/pixellab_monge: Idle/Walk/Soco/SocoGigante, e
# "attack_big" é o clipe da Penitência cheia (ver monk_penance.gd). Morte
# ainda é o idle (não tem folha de morte). Nível sem folha nova cai no pack.
# 2026-09-30: as folhas foram REFEITAS fora daqui (não gerar de novo por cima):
# N1 = Mon1k do CraftPix (parado/andar) + soco/soco gigante do PixelLab pelo
# personagem criado do quadro dele; N2/N3 = andar por esqueleto com o ritmo
# CraftPix (work/monge-n2-andar-2026-09-30/). Backup em ../backups/monge-antes-2026-09-30/.
MONGE_NOVO = PACK + "/Monks/pixellab_monge/Monge%d_%s_%s-Sheet.png"


def monk(k: int) -> dict:
    dirs = {"down": "front", "up": "back", "side": "left"}
    if _res_to_path(MONGE_NOVO % (k, "Idle", "front")).exists():
        # O quadro é quadrado e a folha tem uma linha só: lado = altura.
        # N1 veio em 32 e N3 (o inquisidor) em 48 — de propósito, é o degrau
        # de imponência que o usuário cobrou.
        lado = Image.open(_res_to_path(MONGE_NOVO % (k, "Idle", "front"))).height

        def n(anim: str):
            return {f: grid(MONGE_NOVO % (k, anim, dirs[f]), lado, lado) for f in FACINGS}
        return {"idle": n("Idle"), "walk": n("Walk"), "attack": n("Soco"), "attack_big": n("SocoGigante"), "death": n("Idle")}
    base = "%s/Mon%dk_%%s_%%s-Sheet.png" % (MONKS, k)

    def m(anim: str, face: str):
        return grid(base % (anim, face), 32, 32)

    dirs = {"down": "front", "up": "back", "side": "left"}
    out = {}
    for anim, src in [("idle", "Idle"), ("walk", "Walk"), ("attack", "Pray"), ("death", "Pray")]:
        out[anim] = {f: m(src, dirs[f]) for f in FACINGS}
    return out


def four_rows(prefix: str, idle: str, walk: str, attack: str, death: str) -> dict:
    rows = {"down": 0, "up": 3, "side": 2}

    def r(name: str):
        return {f: grid("%s/%s" % (prefix, name), 32, 32, rows[f]) for f in FACINGS}

    return {"idle": r(idle), "walk": r(walk), "attack": r(attack), "death": r(death)}


# CULTISTA/PADRE NOVOS (2026-09-22, orçamento PixelLab reduzido: só walk +
# attack nos 3 sentidos e idle no "down"; ver docs/HANDOFF_religiosos_2026-09-22.md).
# "up"/"side" não tem idle próprio — usam o walk também parado (1º quadro),
# igual ao pedido do usuário ("os outros usa walk mesmo"); e morte reusa o
# attack, não tem folha própria (dispensada pelo usuário).
NOVO = PACK + "/%s/pixellab_%s/%s%d_%s_%s-Sheet.png"


def _personagem_novo(pasta: str, prefixo: str, lado: int, nivel: int = 1) -> dict | None:
    dirs = {"down": "front", "up": "back", "side": "left"}
    idle_front = NOVO % (pasta, prefixo, prefixo.capitalize(), nivel, "Idle", "front")
    if not _res_to_path(idle_front).exists():
        return None
    # O LADO VEM DA FOLHA, não do argumento (2026-09-22): tools/monta_folhas_
    # pixellab.py monta cada nível na célula do MAIOR quadro daquele nível (o
    # ataque do v3 vem numa tela maior), então 32/40/48 chumbado cortava tudo.
    lado = Image.open(_res_to_path(idle_front)).height

    def n(anim: str, facings=FACINGS):
        return {f: grid(NOVO % (pasta, prefixo, prefixo.capitalize(), nivel, anim, dirs[f]), lado, lado) for f in facings}
    walk = n("Walk")
    idle = {"down": n("Idle", ["down"])["down"]}
    for f in ("up", "side"):
        idle[f] = [walk[f][0]]
    attack = n("Attack")
    return {"idle": idle, "walk": walk, "attack": attack, "death": attack}


def cultist() -> dict:
    novo = _personagem_novo("Cultistas", "cultista", 32)
    if novo:
        return novo
    return four_rows(PACK + "/Cultistas", "Cultist6_Idle.png", "Cultist6_Walk.png", "Cultist6_Pray.png", "Cultist6_Pray.png")


# LÍDER = JESUS (2026-10-01): 3 personagens PixelLab v3 (N1 peregrino 48, N2 paixão 48,
# N3 ressuscitado 56); parado/andar desenhados por código, ataque do PixelLab.
# Receita e IDs em docs/notas/troops__religious_leader.md#arte-nova.
def leader(nivel: int = 1) -> dict:
    novo = _personagem_novo("Lider", "lider", 32, nivel)
    if novo:
        return novo
    p = PACK + "/Lider"
    rows = {"down": 0, "up": 3, "side": 2}
    idle = {f: grid(p + "/Leader_Idle.png", 32, 32, rows[f]) for f in FACINGS}
    walk = {f: grid(p + "/Leader_Walk.png", 32, 32, rows[f]) for f in FACINGS}
    summon = grid(p + "/Leader_summon.png", 32, 32)
    return {"idle": idle, "walk": walk, "attack": {f: summon for f in FACINGS}, "death": {f: summon for f in FACINGS}}


def priest(nivel: int = 2) -> dict:
    # Padre tem escada de verdade (2026-09-22, "essa tropa nv1 tá mto grande":
    # o que era o único personagem virou N2; N1 (32px, acólito simples) e N3
    # (48px, bispo ornamentado) são personagens novos. Pé alinhado à mão nas
    # folhas (Padre2 subiu 4px, Padre3 subiu 8px), igual ao Monge.
    tam = {1: 32, 2: 40, 3: 48}[nivel]
    novo = _personagem_novo("Priest", "padre", tam, nivel)
    if novo:
        return novo
    p = PACK + "/Priest"
    dirs = {"down": "front", "up": "back", "side": "left"}
    idle = {f: grid("%s/Priest_Idle_%s.png" % (p, dirs[f]), 32, 48) for f in FACINGS}
    walk = {f: grid("%s/Priest_Walk_%s.png" % (p, dirs[f]), 32, 48) for f in FACINGS}
    spell = grid(p + "/Priest_making_spell.png", 32, 48)
    speech = grid(p + "/Priest_speech.png", 32, 48)
    return {"idle": idle, "walk": walk, "attack": {f: spell for f in FACINGS}, "death": {f: speech for f in FACINGS}}


TROOPS = {
    # "foot" = metade da célula do NÍVEL 1 + 15: a convenção de
    # tools/monta_folhas_pixellab.py (pé 15 px abaixo do centro da célula).
    # Os valores antigos (31/30/29) eram da montagem que cortava os quadros.
    "Monge": {"dir": "scenes/Tropas/Monge", "levels": [monk(1), monk(2), monk(3)], "radius": 7.0, "foot": 35},
    "Cultista": {"dir": "scenes/Tropas/Cultista", "levels": [cultist()] * 3, "radius": 7.0, "foot": 37},
    "Padre": {"dir": "scenes/Tropas/Padre", "levels": [priest(1), priest(2), priest(3)], "radius": 7.0, "foot": 37},
    "LiderReligioso": {"dir": "scenes/Tropas/LiderReligioso", "levels": [leader(1), leader(2), leader(3)], "radius": 8.0, "foot": 45},
}


def build_scene(name: str, cfg: dict) -> Path:
    ext: dict[str, str] = {}
    subs: list[str] = []
    anims: list[str] = []
    for level, table in enumerate(cfg["levels"], start=1):
        for anim in ["idle", "walk", "attack", "attack_big", "death"]:
            if anim not in table:
                continue
            for facing in FACINGS:
                frames = table[anim][facing]
                if not frames:
                    continue
                ids = []
                for i, (res, x, y, w, h) in enumerate(frames):
                    if res not in ext:
                        ext[res] = "tex_%d" % (len(ext) + 1)
                    sid = "AT_%s_%s_lvl%d_%d" % (anim, facing, level, i)
                    subs.append('[sub_resource type="AtlasTexture" id="%s"]\natlas = ExtResource("%s")\nregion = Rect2(%d, %d, %d, %d)\n' % (sid, ext[res], x, y, w, h))
                    ids.append(sid)
                frame_lines = ", ".join('{\n"duration": 1.0,\n"texture": SubResource("%s")\n}' % s for s in ids)
                loop = 1 if anim in ("idle", "walk") else 0
                anims.append('{\n"frames": [%s],\n"loop": %s,\n"name": &"%s_%s_lvl%d",\n"speed": %.1f\n}' % (frame_lines, "true" if loop else "false", anim, facing, level, FPS))
    head = '[gd_scene load_steps=%d format=3]\n\n' % (len(ext) + len(subs) + 3)
    ext_lines = "".join('[ext_resource type="Texture2D" path="%s" id="%s"]\n' % (res, eid) for res, eid in ext.items())
    shape = '[sub_resource type="CircleShape2D" id="CircleShape2D_%s"]\nradius = %.1f\n\n' % (name, cfg["radius"])
    frames_res = '[sub_resource type="SpriteFrames" id="SpriteFrames_%s"]\nanimations = [%s]\n\n' % (name, ", ".join(anims))
    # O pé: nas folhas de 64 px das outras tropas o último pixel do corpo fica
    # ~13 px abaixo do centro do quadro; "foot" é essa linha nesta folha, e o
    # sprite desloca pra alinhar o pé no mesmo lugar.
    first = cfg["levels"][0]["idle"]["down"][0]
    foot_offset = 13 - (cfg["foot"] - first[4] // 2)
    nodes = (
        '[node name="%s" type="CharacterBody2D"]\nz_index = 1\ncollision_mask = 6\n\n'
        '[node name="CollisionShape2D" type="CollisionShape2D" parent="."]\nposition = Vector2(0, -1)\nshape = SubResource("CircleShape2D_%s")\n\n'
        '[node name="AnimatedSprite2D" type="AnimatedSprite2D" parent="."]\nposition = Vector2(0, %d)\nsprite_frames = SubResource("SpriteFrames_%s")\nanimation = &"idle_down_lvl1"\nautoplay = "idle_down_lvl1"\n'
    ) % (name, name, foot_offset, name)
    out_dir = ROOT / cfg["dir"]
    out_dir.mkdir(parents=True, exist_ok=True)
    out = out_dir / ("%s.tscn" % name)
    out.write_text(head + ext_lines + "\n" + shape + "".join(subs) + "\n" + frames_res + nodes)
    return out


# --- avatar do herói (Padre) --------------------------------------------------
# Formato de HERO_AVATAR_ART: quadros quadrados, linha 0 = sul, 1 = norte,
# 2 = lado olhando pra esquerda; toda linha com o MESMO número de quadros
# (linha curta repete o último quadro).

def build_hero_sheets() -> list[Path]:
    fs = 48
    table = priest()
    out_dir = ROOT / "scenes/herois/Religiosos/sprites"
    out_dir.mkdir(parents=True, exist_ok=True)
    written = []
    for anim in ["idle", "walk", "attack", "death"]:
        rows = [table[anim][f] for f in FACINGS]
        n = max(len(r) for r in rows)
        sheet = Image.new("RGBA", (fs * n, fs * 3), (0, 0, 0, 0))
        for r, frames in enumerate(rows):
            for c in range(n):
                res, x, y, w, h = frames[min(c, len(frames) - 1)]
                im = Image.open(_res_to_path(res)).convert("RGBA").crop((x, y, x + w, y + h))
                sheet.paste(im, ((fs - w) // 2 + c * fs, (fs - h) // 2 + r * fs), im)
        p = out_dir / ("religiosos_%s.png" % anim)
        sheet.save(p)
        written.append(p)
        print("%s: %d quadros" % (p.name, n))
    return written


def main() -> int:
    for name, cfg in TROOPS.items():
        print("cena", build_scene(name, cfg).relative_to(ROOT))
    if "--heroi" in sys.argv:
        build_hero_sheets()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
