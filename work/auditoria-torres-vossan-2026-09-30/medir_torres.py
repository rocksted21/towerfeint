"""Mede as torres de cada herói direto das .tscn (sem abrir o Godot).

Para cada cena: acha todos os Sprite2D/AnimatedSprite2D visíveis, resolve o
quadro 0 da animação default, aplica a cadeia de transform (posição/escala) e
compõe a arte em coordenadas da RAIZ da torre (raiz = centro da célula do pé,
chão da célula em y=+16). Nível 2/3 = cena _NivelN pendurada com
position = -torre1.position (TowerLevelArt._align_level_scene_to_torre1).
"""
import json, os, re, sys
from PIL import Image

ROOT = "/Users/lucian/Projetos Rocksted/Arcane Feint/new-game-project"
OUT = os.path.dirname(os.path.abspath(__file__))


def res_path(p):
    return os.path.join(ROOT, p.replace("res://", ""))


def to_py(val):
    v = val.strip()
    v = re.sub(r'ExtResource\("([^"]+)"\)', r'("ext","\1")', v)
    v = re.sub(r'SubResource\("([^"]+)"\)', r'("sub","\1")', v)
    v = re.sub(r'&"', '"', v)
    v = re.sub(r'\bVector2i?\(', '(', v)
    v = re.sub(r'\bRect2i?\(', '(', v)
    v = re.sub(r'\bColor\(', '(', v)
    v = re.sub(r'\btrue\b', 'True', v)
    v = re.sub(r'\bfalse\b', 'False', v)
    v = re.sub(r'\bnull\b', 'None', v)
    try:
        return eval(v, {"__builtins__": {}}, {})
    except Exception:
        return val


def parse_tscn(path):
    text = open(path, encoding="utf-8").read()
    ext, sub, nodes = {}, {}, []
    blocks = re.split(r'^(?=\[)', text, flags=re.M)
    for b in blocks:
        m = re.match(r'\[(\w+)([^\]]*)\]\n?', b)
        if not m:
            continue
        kind, attrs = m.group(1), m.group(2)
        a = dict(re.findall(r'(\w+)=("[^"]*"|[^\s\]]+)', attrs))
        a = {k: v.strip('"') for k, v in a.items()}
        body = b[m.end():]
        props = {}
        # propriedades: key = valor (valor pode ocupar várias linhas até fechar colchetes)
        cur_key, cur_val, depth = None, "", 0
        for line in body.split("\n"):
            if cur_key is None:
                mm = re.match(r'^([\w/]+) = (.*)$', line)
                if not mm:
                    continue
                cur_key, cur_val = mm.group(1), mm.group(2)
            else:
                cur_val += "\n" + line
            depth = cur_val.count("[") + cur_val.count("{") + cur_val.count("(") - cur_val.count("]") - cur_val.count("}") - cur_val.count(")")
            if depth <= 0:
                props[cur_key] = cur_val
                cur_key, cur_val = None, ""
        if kind == "ext_resource":
            ext[a["id"]] = a
        elif kind == "sub_resource":
            sub[a["id"]] = {"type": a.get("type"), "props": props}
        elif kind == "resource":
            sub["__resource__"] = {"type": "SpriteFrames", "props": props}
        elif kind == "node":
            nodes.append({"attrs": a, "props": props})
    return ext, sub, nodes


_img_cache = {}


def load_img(p):
    if p not in _img_cache:
        _img_cache[p] = Image.open(res_path(p)).convert("RGBA")
    return _img_cache[p]


def resolve_tex(ref, ext, sub):
    """ref = ("ext",id) | ("sub",id) -> PIL image (recortado se AtlasTexture)."""
    if ref is None:
        return None
    k, i = ref
    if k == "ext":
        return load_img(ext[i]["path"])
    s = sub.get(i)
    if s is None:
        return None
    if s["type"] == "AtlasTexture":
        atlas = to_py(s["props"].get("atlas", "None"))
        img = resolve_tex(atlas, ext, sub)
        reg = to_py(s["props"].get("region", "None"))
        if img is not None and isinstance(reg, tuple):
            x, y, w, h = [int(round(v)) for v in reg]
            img = img.crop((x, y, x + w, y + h))
        return img
    return None


def sprite_frames(sf_ref, sub):
    s = sub.get(sf_ref[1])
    if not s:
        return {}
    anims = to_py(s["props"].get("animations", "[]"))
    out = {}
    if isinstance(anims, list):
        for an in anims:
            out[an.get("name")] = [f.get("texture") for f in an.get("frames", [])]
    return out


def compose(path, parent_offset=(0.0, 0.0), parent_scale=(1.0, 1.0), root_pos_override=None, layers=None, depth=0):
    """Devolve lista de (img, x, y, sx, sy) em coords da raiz da cena-mãe."""
    if layers is None:
        layers = []
    ext, sub, nodes = parse_tscn(path)
    xf = {}  # caminho -> (ox, oy, sx, sy, visible)
    for n in nodes:
        a, p = n["attrs"], n["props"]
        name = a["name"]
        parent = a.get("parent")
        if parent is None:
            key = "."
            pos = to_py(p.get("position", "(0,0)"))
            if root_pos_override is not None:
                pos = root_pos_override
            sc = to_py(p.get("scale", "(1,1)"))
            vis = to_py(p.get("visible", "True"))
            ox = parent_offset[0] + pos[0] * parent_scale[0]
            oy = parent_offset[1] + pos[1] * parent_scale[1]
            xf[key] = (ox, oy, parent_scale[0] * sc[0], parent_scale[1] * sc[1], vis is not False)
            continue
        pkey = parent
        key = name if parent == "." else parent + "/" + name
        if pkey not in xf:
            continue
        pox, poy, psx, psy, pvis = xf[pkey]
        pos = to_py(p.get("position", "(0,0)"))
        sc = to_py(p.get("scale", "(1,1)"))
        vis = to_py(p.get("visible", "True"))
        ox, oy = pox + pos[0] * psx, poy + pos[1] * psy
        sx, sy = psx * sc[0], psy * sc[1]
        visible = pvis and vis is not False
        xf[key] = (ox, oy, sx, sy, visible)
        if not visible:
            continue
        inst = a.get("instance")
        if inst:
            m = re.match(r'ExtResource\("([^"]+)"\)', inst)
            if m and depth < 3:
                sp = ext[m.group(1)]["path"]
                if sp.endswith(".tscn"):
                    compose(res_path(sp), (ox, oy), (sx, sy), None, layers, depth + 1)
            continue
        t = a.get("type")
        img = None
        if t == "AnimatedSprite2D" and "sprite_frames" in p:
            sfr = to_py(p["sprite_frames"])
            fext, fsub = ext, sub
            if sfr[0] == "ext":
                fext, fsub, _ = parse_tscn(res_path(ext[sfr[1]]["path"]))
                sfr = ("sub", "__resource__")
            frames = sprite_frames(sfr, fsub)
            anim = to_py(p.get("autoplay", '""')) or to_py(p.get("animation", '"default"')) or "default"
            fl = frames.get(anim) or frames.get("default") or next(iter(frames.values()), [])
            fi = int(to_py(p.get("frame", "0")) or 0)
            if fl:
                img = resolve_tex(fl[min(fi, len(fl) - 1)], fext, fsub)
        elif t == "Sprite2D" and "texture" in p:
            img = resolve_tex(to_py(p["texture"]), ext, sub)
            if img is not None:
                if to_py(p.get("region_enabled", "False")) is True:
                    x, y, w, h = [int(round(v)) for v in to_py(p["region_rect"])]
                    img = img.crop((x, y, x + w, y + h))
                hf = int(to_py(p.get("hframes", "1")))
                vf = int(to_py(p.get("vframes", "1")))
                if hf > 1 or vf > 1:
                    fw, fh = img.width // hf, img.height // vf
                    fr = int(to_py(p.get("frame", "0")))
                    cx, cy = (fr % hf) * fw, (fr // hf) * fh
                    img = img.crop((cx, cy, cx + fw, cy + fh))
        if img is None:
            continue
        if to_py(p.get("flip_h", "False")) is True:
            img = img.transpose(Image.FLIP_LEFT_RIGHT)
        off = to_py(p.get("offset", "(0,0)"))
        centered = to_py(p.get("centered", "True")) is not False
        w, h = img.width * abs(sx), img.height * abs(sy)
        x0 = ox + off[0] * sx - (w / 2 if centered else 0)
        y0 = oy + off[1] * sy - (h / 2 if centered else 0)
        layers.append((img, x0, y0, abs(sx), abs(sy), key))
    return layers, xf


def render(layers):
    """Rasteriza em coords da raiz; devolve (img, ox, oy) onde ox,oy = posição da raiz na imagem."""
    if not layers:
        return None, 0, 0
    xs0 = min(l[1] for l in layers)
    ys0 = min(l[2] for l in layers)
    xs1 = max(l[1] + l[0].width * l[3] for l in layers)
    ys1 = max(l[2] + l[0].height * l[4] for l in layers)
    W, H = int(round(xs1 - xs0)) + 2, int(round(ys1 - ys0)) + 2
    can = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    for img, x0, y0, sx, sy, _ in layers:
        im = img
        if sx != 1 or sy != 1:
            im = img.resize((max(1, int(round(img.width * sx))), max(1, int(round(img.height * sy)))), Image.NEAREST)
        can.alpha_composite(im, (int(round(x0 - xs0)), int(round(y0 - ys0))))
    return can, -xs0, -ys0


def level_paths(base):
    return [base, base.replace(".tscn", "_Nivel2.tscn"), base.replace(".tscn", "_Nivel3.tscn")]


HEROES = ["orc", "vampire", "infernal", "slime", "religiosos"]
SLOTS = ["melee_base", "melee_especial", "alcance", "especial"]
PREFIX = {"orc": "Orc", "vampire": "Vampire", "infernal": "Infernal", "slime": "Slime", "religiosos": "Religiosos"}
SLOTFILE = {"melee_base": "MeleeBase", "melee_especial": "MeleeEspecial", "alcance": "Alcance", "especial": "Especial"}


def scene_for(hero, slot):
    if hero == "vampire" and slot == "especial":
        return os.path.join(ROOT, "scenes/torres/Torre_Vampire_Banheira.tscn")
    return os.path.join(ROOT, "scenes/torres/Torre_%s_%s.tscn" % (PREFIX[hero], SLOTFILE[slot]))


def measure():
    result = {}
    renders = {}
    for hero in HEROES:
        for slot in SLOTS:
            base = scene_for(hero, slot)
            _, _, bnodes = parse_tscn(base)
            t1 = (0.0, 0.0)
            for n in bnodes:
                if n["attrs"].get("name") == "torre1" and n["attrs"].get("parent") == ".":
                    t1 = to_py(n["props"].get("position", "(0,0)"))
            for lv, sp in enumerate(level_paths(base), start=1):
                if not os.path.exists(sp):
                    continue
                if lv == 1:
                    layers, _ = compose(sp)
                else:
                    # cena de nível pendurada em torre1, com position = -torre1.position
                    layers, _ = compose(sp, parent_offset=(t1[0], t1[1]), root_pos_override=(-t1[0], -t1[1]))
                img, rx, ry = render(layers)
                if img is None:
                    continue
                bb = img.getbbox()
                if bb is None:
                    continue
                crop = img.crop(bb)
                # coords da arte visível relativas à raiz (y=+16 = chão da célula do pé)
                left = bb[0] - rx
                top = bb[1] - ry
                right = bb[2] - rx
                bottom = bb[3] - ry
                cols = len(set(p for p in crop.getdata() if p[3] > 0))
                key = "%s/%s/%d" % (hero, slot, lv)
                result[key] = {
                    "w": crop.width, "h": crop.height,
                    "left": round(left, 1), "right": round(right, 1),
                    "top": round(top, 1), "foot": round(bottom, 1),
                    "cores": cols,
                    "scales": sorted(set((round(l[3], 3)) for l in layers)),
                    "sprites": [l[5] for l in layers],
                    "scene": os.path.basename(sp),
                }
                renders[key] = (crop, left, top)
    return result, renders


if __name__ == "__main__":
    res, rend = measure()
    json.dump(res, open(os.path.join(OUT, "medidas.json"), "w"), indent=1, ensure_ascii=False)
    for k, v in res.items():
        print("%-32s %3dx%-3d top=%6.1f foot=%5.1f  L=%6.1f R=%6.1f cores=%3d esc=%s  %s" % (
            k, v["w"], v["h"], v["top"], v["foot"], v["left"], v["right"], v["cores"], v["scales"], ",".join(v["sprites"])))
    import pickle
    pickle.dump({k: (v[0].tobytes(), v[0].size, v[1], v[2]) for k, v in rend.items()}, open(os.path.join(OUT, "renders.pkl"), "wb"))
