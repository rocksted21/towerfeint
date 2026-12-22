#!/usr/bin/env python3
"""CLI: spritesheets de herói -> SpriteFrames (.tres) + cena de animação (.tscn).

    python3 tools/build_hero_anim_scenes.py            # todos os heróis
    python3 tools/build_hero_anim_scenes.py orc slime  # só esses

POR QUE ISTO EXISTE (2026-09-05, pedido do usuário: "crie pra mim as cenas dos
heróis com as animações que temos lá, pq daí fica mais fácil de eu criar essas
animações e botar no frame certo o hit"):

No JOGO o herói não é um nó — ele é desenhado na unha pelo MatchRenderer,
recortando a folha de sprites quadro a quadro (ver _draw_character_frame). Isso
é ótimo em partida (zero nós, mesma folha servindo herói e tropa) e péssimo pra
AUTORAR animação: não dá pra dar play, não dá pra passar quadro a quadro, não
dá pra ver em que quadro o machado encosta.

Estas cenas são a bancada. Elas NÃO entram na partida — o jogo continua
desenhando como sempre. Elas existem pra abrir no editor (ou na bancada, ver
scenes/herois/HeroAnimLab.tscn) e conferir o quadro do "hit", que é o número
que vai pra scripts/data/impact_frames.gd.

TUDO É LIDO DO PNG, nada é chumbado: quantidade de quadros = largura/lado,
direções = altura/lado. Trocou a arte por uma de 8 quadros, roda de novo e as
cenas se ajustam sozinhas.

Convenção das folhas (mesma de tools/gif_to_hero_sheet.py e do
match_renderer._direction_row): linha 0 = sul (down), 1 = norte (up),
2 = lado (side, olhando pra ESQUERDA, sem espelhar).
"""
from __future__ import annotations

import sys
from pathlib import Path

from PIL import Image

# lado do quadro por herói — o mesmo "frame_size" de HERO_AVATAR_ART.
HEROES = {
    "orc": {"dir": "scenes/herois/Orc/spritesnovos", "frame_size": 68, "title": "Gorlas"},
    "vampire": {"dir": "scenes/herois/Vampire/sprites", "frame_size": 64, "title": "Velara"},
    "infernal": {"dir": "scenes/herois/Infernal/sprites", "frame_size": 68, "title": "Zarak"},
    "slime": {"dir": "scenes/herois/slime/sprites", "frame_size": 56, "title": "Slime"},
    "religiosos": {"dir": "scenes/herois/Religiosos/sprites", "frame_size": 68, "title": "Vossan"},
    "natureza": {"dir": "scenes/herois/Natureza/sprites", "frame_size": 68, "title": "Natureza"},
    # ALDRAN (2026-10-04), PixelLab v3 -- tools/monta_heroi_reino_humano.py é do Espadachim velho, NÃO rodar.
    "reino_humano": {"dir": "scenes/herois/ReinoHumano/sprites", "frame_size": 68, "title": "ReinoHumano"},
}
# stun entrou em 2026-09-07: a folha existe desde scripts/match/hero_stun.gd e
# ficava de fora da bancada, então ninguém conseguia conferir onde a pose de
# atordoado começa. victory e stun são de UMA direção (sul) de propósito — as
# linhas vazias da folha são puladas sozinhas por _row_is_empty.
ANIMS = ["idle", "walk", "attack", "death", "victory", "stun"]
ROWS = [("down", 0), ("up", 1), ("side", 2)]
# Mesmo ritmo do jogo (game.SPRITE_FPS) — a bancada tem que mostrar a animação
# na velocidade em que ela vai rodar, senão o "hit" parece cair em outro lugar.
FPS = 12.0
# attack fica em loop de propósito: no jogo essa MESMA folha toca repetida
# enquanto o herói sustenta um ritual (ver match_renderer._draw_hero,
# loop_animation), então é assim que ela precisa ser conferida — se o último
# quadro não voltar pra pose do primeiro, o tranco aparece aqui.
LOOPING = {"idle": True, "walk": True, "attack": True, "death": False, "victory": False, "stun": True}


def _row_is_empty(im: Image.Image, fs: int, row: int) -> bool:
    strip = im.crop((0, fs * row, im.width, fs * (row + 1)))
    return strip.getbbox() is None


def build_hero(root: Path, key: str, cfg: dict) -> list[str]:
    folder = root / cfg["dir"]
    fs = int(cfg["frame_size"])
    atlases: list[str] = []
    ext: dict[str, str] = {}
    anims: list[str] = []
    notes: list[str] = []
    for anim in ANIMS:
        png = folder / f"{key}_{anim}.png"
        if not png.exists():
            continue
        im = Image.open(png).convert("RGBA")
        frames = im.width // fs
        rows = im.height // fs
        if frames <= 0 or rows <= 0:
            continue
        res_id = f"tex_{anim}"
        ext[res_id] = f"res://{cfg['dir']}/{png.name}"
        for name, row in ROWS:
            if row >= rows or _row_is_empty(im, fs, row):
                continue
            entries = []
            for i in range(frames):
                aid = f"A_{anim}_{name}_{i}"
                atlases.append(
                    f'[sub_resource type="AtlasTexture" id="{aid}"]\n'
                    f'atlas = ExtResource("{res_id}")\n'
                    f"region = Rect2({i * fs}, {row * fs}, {fs}, {fs})\n"
                )
                entries.append(f'{{\n"duration": 1.0,\n"texture": SubResource("{aid}")\n}}')
            anims.append(
                "{\n"
                f'"frames": [{", ".join(entries)}],\n'
                f'"loop": {"true" if LOOPING.get(anim, True) else "false"},\n'
                f'"name": &"{anim}_{name}",\n'
                f'"speed": {FPS}\n'
                "}"
            )
        notes.append(f"{anim}: {frames} quadros x {rows} direções")

    if not anims:
        return [f"{key}: nenhuma folha encontrada em {cfg['dir']}"]

    steps = len(atlases) + len(ext)
    head = [f'[gd_resource type="SpriteFrames" load_steps={steps + 1} format=3]\n']
    for res_id, path in ext.items():
        head.append(f'[ext_resource type="Texture2D" path="{path}" id="{res_id}"]')
    tres = "\n".join(head) + "\n\n" + "\n".join(atlases) + "\n[resource]\nanimations = [" + ", ".join(anims) + "]\n"
    frames_path = folder / f"{key}_frames.tres"
    frames_path.write_text(tres, encoding="utf-8")

    # DUAS saídas, de propósito:
    #
    # 1) <key>_anim.tscn — a bancada crua de sempre (um AnimatedSprite2D solto,
    #    autoplay no ataque). Escala 4 porque o quadro tem ~64px e contar dedo a
    #    dedo onde a arma encosta pede pixel grande.
    #
    # 2) <key>_hero.tscn — A CENA DO HERÓI (2026-09-07, pedido do usuário: "não
    #    temos uma cena de um herói específico, está tudo no código"). Mesma
    #    folha, mas com script (HeroAnimScene) e o Marker2D do ponto de impacto:
    #    é a referência visual que o código tem que reproduzir, e é dela que sai
    #    o instante (impact_time) em que o FX do ultimate deve acender.
    scene = (
        '[gd_scene load_steps=2 format=3]\n\n'
        f'[ext_resource type="SpriteFrames" path="res://{cfg["dir"]}/{key}_frames.tres" id="frames"]\n\n'
        f'[node name="{cfg["title"]}Anim" type="AnimatedSprite2D"]\n'
        'texture_filter = 1\n'
        'scale = Vector2(4, 4)\n'
        'sprite_frames = ExtResource("frames")\n'
        'animation = &"attack_side"\n'
        'autoplay = "attack_side"\n'
    )
    scene_path = folder / f"{key}_anim.tscn"
    scene_path.write_text(scene, encoding="utf-8")

    hero_path = build_hero_scene(root, key, cfg, folder)
    return [f"{key}: {frames_path.name} + {scene_path.name} + {hero_path.name}  ({'; '.join(notes)})"]


def build_hero_scene(root: Path, key: str, cfg: dict, folder: Path) -> Path:
    """A cena do herói: sprite + ponto de impacto + script, um arquivo por herói.

    Fica na PASTA DO HERÓI (scenes/herois/<Hero>/<key>_hero.tscn) e não dentro
    de sprites/, porque é ela que se abre pra olhar o herói — a pasta de
    sprites é matéria-prima.
    """
    hero_dir = folder.parent if folder.name in ("sprites", "spritesnovos") else folder
    scene = (
        '[gd_scene load_steps=3 format=3]\n\n'
        f'[ext_resource type="SpriteFrames" path="res://{cfg["dir"]}/{key}_frames.tres" id="frames"]\n'
        '[ext_resource type="Script" path="res://scripts/heroes/hero_anim_scene.gd" id="script"]\n\n'
        f'[node name="{cfg["title"]}" type="Node2D"]\n'
        'script = ExtResource("script")\n'
        f'hero_key = "{key}"\n'
        'animation = "attack_side"\n'
        'flip_h = false\n'
        'fps = 12.0\n\n'
        '[node name="Sprite" type="AnimatedSprite2D" parent="."]\n'
        'texture_filter = 1\n'
        'scale = Vector2(4, 4)\n'
        'sprite_frames = ExtResource("frames")\n'
        'animation = &"attack_side"\n'
        'autoplay = "attack_side"\n\n'
        # (Sem comentário dentro do .tscn: o parser de cena do Godot não tem
        # sintaxe de comentário — o que este Marker2D é está escrito em
        # HeroAnimScene.impact_position.)
        '[node name="ImpactPoint" type="Marker2D" parent="."]\n'
        f'position = Vector2({cfg["frame_size"] * 1.5:.1f}, 0)\n'
    )
    hero_scene_path = hero_dir / f"{key}_hero.tscn"
    hero_scene_path.write_text(scene, encoding="utf-8")
    return hero_scene_path


def main(argv: list[str]) -> int:
    root = Path(__file__).resolve().parent.parent
    keys = argv[1:] or list(HEROES)
    for key in keys:
        cfg = HEROES.get(key)
        if cfg is None:
            print(f"herói desconhecido: {key} (conhecidos: {', '.join(HEROES)})")
            continue
        for line in build_hero(root, key, cfg):
            print(line)
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv))
