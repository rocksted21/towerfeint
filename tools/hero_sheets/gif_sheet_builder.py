"""Núcleo do conversor GIF-por-direção -> spritesheet de herói.

Formato de saída (o que scripts/rendering/match_renderer.gd espera):

  * um PNG por animação (idle / walk / attack / death);
  * frames da animação lado a lado no eixo X (coluna = frame);
  * uma LINHA por direção, nesta ordem fixa -- ver _direction_row():
        linha 0 = down  (sul / south)
        linha 1 = up    (norte / north)
        linha 2 = side  (lado)
  * todos os frames são quadrados de lado `frame_size`; o jogo estica o
    frame inteiro pra uma caixa fixa na tela (HERO_DRAW_SIZE), então
    `frame_size` é só "quantos px do PNG formam um frame" -- pode ser
    qualquer valor, é por-herói (HERO_AVATAR_ART[...]["frame_size"]).

Convenção do LADO: o asset base olha pra ESQUERDA sem flip (ver o
comentário em match_renderer.gd::_draw_hero, ~linha 1230). O jogo espelha
sozinho via `flip_h` pro time que avança pra direita
(troop_visuals._should_flip_side_sprite). O PixelLab exporta a direção
"West" já olhando pra esquerda, então NÃO espelhamos por padrão -- só se
`mirror_side=True` for pedido (escape hatch pra quando a arte vier ao
contrário).
"""
from __future__ import annotations

import re
from dataclasses import dataclass, field
from pathlib import Path

from PIL import Image, ImageSequence

# linha do spritesheet <- direção (ordem obrigatória, ver _direction_row)
ROW_ORDER: list[str] = ["south", "north", "side"]

# aliases de direção aceitos no nome do arquivo -> chave canônica.
# "side" é alimentado pelo GIF "west" (o lado que o PixelLab exporta).
_DIR_ALIASES: list[tuple[str, tuple[str, ...]]] = [
    ("south", ("south", "down", "_s")),
    ("north", ("north", "up", "_n")),
    ("side", ("west", "left", "side", "_w")),
]

# animação <- palavras no nome do arquivo. Ordem importa: o PixelLab
# prefixa TODO export com "Idle_", então "walk"/"attack"/"death" têm que
# ser testados ANTES de "idle" pra esse prefixo não roubar tudo.
_ANIM_RULES: list[tuple[str, tuple[str, ...]]] = [
    ("walk", ("walk", "run", "march")),
    ("attack", ("attack", "swing", "hammer", "flail", "slash", "strike", "hit", "cast")),
    ("death", ("death", "die", "dead", "dying")),
    ("victory", ("victory", "win", "cheer", "dance", "celebrat")),
    ("stun", ("stun", "daze", "dizzy")),
    ("idle", ("idle", "stand", "breath")),
]

CANONICAL_ANIMS: tuple[str, ...] = ("idle", "walk", "attack", "death", "victory", "stun")

# Animações que existem numa direção SÓ. A pose de vitória (2026-09-04) só
# aparece na tela de fim de partida, de frente pro jogador -- não faz sentido
# gerar norte/lado dela no PixelLab, e o export vem como um "victory.gif"
# seco, sem sufixo de direção. Sem esta lista o conversor descartaria o
# arquivo por não conseguir classificar a direção.
#
# "stun" e "death" entraram na mesma lista em 2026-09-07: o atordoado encara a
# tela (ver scripts/match/hero_stun.gd) e a queda que abre a pose também, então
# os dois exports vêm como "stun.gif"/"death.gif" secos. Estar aqui NÃO impede
# um export com direção -- a lista só é consultada quando o nome do arquivo não
# traz nenhuma (ver discover), então um "death_side.gif" futuro continua indo
# pra linha certa.
_SINGLE_DIR_ANIMS: frozenset[str] = frozenset({"victory", "death", "stun"})
_SINGLE_DIR_DEFAULT = "south"

# fallback de textura quando uma animação não foi gerada ainda
# (_character_texture faz art.get(anim, art["idle"]) de qualquer jeito,
# mas a entrada .gd fica mais honesta apontando pro vizinho mais parecido).
_ANIM_FALLBACK: dict[str, str] = {"idle": "walk", "death": "attack", "walk": "idle", "attack": "idle", "victory": "idle", "stun": "death"}


def classify_direction(stem: str) -> str | None:
    low = stem.lower()
    for canon, aliases in _DIR_ALIASES:
        for a in aliases:
            if a.startswith("_"):
                if re.search(rf"(^|[_\-]){a[1:]}([_\-]|$)", low):
                    return canon
            elif re.search(rf"(^|[_\-]){a}([_\-]|$)", low) or low.endswith(a):
                return canon
    return None


def classify_animation(stem: str) -> str | None:
    low = stem.lower()
    for canon, words in _ANIM_RULES:
        if any(w in low for w in words):
            return canon
    return None


@dataclass
class AnimSource:
    name: str
    by_dir: dict[str, Path] = field(default_factory=dict)


def discover(src_dir: Path) -> dict[str, AnimSource]:
    """Varre *.gif de src_dir e agrupa por (animação, direção)."""
    found: dict[str, AnimSource] = {}
    skipped: list[str] = []
    for gif in sorted(src_dir.glob("*.gif")):
        anim = classify_animation(gif.stem)
        direction = classify_direction(gif.stem)
        if direction is None and anim in _SINGLE_DIR_ANIMS:
            direction = _SINGLE_DIR_DEFAULT
        if anim is None or direction is None:
            skipped.append(f"{gif.name} (anim={anim}, dir={direction})")
            continue
        found.setdefault(anim, AnimSource(anim)).by_dir[direction] = gif
    if skipped:
        print("  ! ignorados (nome não reconhecido):")
        for s in skipped:
            print(f"      {s}")
    return found


def load_gif_frames(path: Path, bg_key: tuple[int, int, int] | None = None) -> list[Image.Image]:
    """Extrai os frames de um GIF como RGBA. Assume frames de canvas cheio
    (é o que o PixelLab exporta); compõe cada frame sobre o anterior por
    segurança quando o GIF usa disposal parcial."""
    im = Image.open(path)
    frames: list[Image.Image] = []
    canvas: Image.Image | None = None
    for raw in ImageSequence.Iterator(im):
        rgba = raw.convert("RGBA")
        if canvas is None:
            canvas = Image.new("RGBA", rgba.size, (0, 0, 0, 0))
        merged = canvas.copy()
        merged.alpha_composite(rgba)
        frames.append(merged)
        if raw.disposal_method != 2:  # 2 = restaura pro fundo; senão acumula
            canvas = merged
    if bg_key is not None:
        frames = [_knock_out_color(f, bg_key) for f in frames]
    return frames


def _knock_out_color(img: Image.Image, key: tuple[int, int, int], tol: int = 8) -> Image.Image:
    px = img.load()
    w, h = img.size
    kr, kg, kb = key
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if abs(r - kr) <= tol and abs(g - kg) <= tol and abs(b - kb) <= tol:
                px[x, y] = (r, g, b, 0)
    return img


def _pad_to(frame: Image.Image, size: int) -> Image.Image:
    if frame.size == (size, size):
        return frame
    out = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    out.alpha_composite(frame, ((size - frame.width) // 2, (size - frame.height) // 2))
    return out


@dataclass
class BuiltSheet:
    anim: str
    image: Image.Image
    frame_count: int
    frame_size: int
    missing_rows: list[str]


def build_sheet(
    anim: str,
    frames_by_dir: dict[str, list[Image.Image]],
    frame_size: int,
    mirror_side: bool = False,
    pad_mode: str = "last",
) -> BuiltSheet:
    """Monta o PNG de UMA animação. `frame_size` é imposto de fora pra todas
    as animações do herói ficarem com o mesmo lado (o jogo só tem um
    frame_size por herói)."""
    present = [d for d in ROW_ORDER if frames_by_dir.get(d)]
    ncols = max((len(frames_by_dir[d]) for d in present), default=1)
    sheet = Image.new("RGBA", (ncols * frame_size, len(ROW_ORDER) * frame_size), (0, 0, 0, 0))
    missing: list[str] = []
    for row_idx, direction in enumerate(ROW_ORDER):
        frames = list(frames_by_dir.get(direction, []))
        if not frames:
            missing.append(direction)
            continue
        if direction == "side" and mirror_side:
            frames = [f.transpose(Image.FLIP_LEFT_RIGHT) for f in frames]
        while len(frames) < ncols:
            frames.append(frames[-1] if pad_mode == "last" else Image.new("RGBA", frames[0].size, (0, 0, 0, 0)))
        for col, frame in enumerate(frames[:ncols]):
            sheet.alpha_composite(_pad_to(frame, frame_size), (col * frame_size, row_idx * frame_size))
    return BuiltSheet(anim, sheet, ncols, frame_size, missing)


def discover_metadata(meta_path: Path, state_index: int = 0) -> dict[str, dict[str, list[Path]]]:
    """Lê o metadata.json de um export 'PNG sequence' do PixelLab (usado pelo
    Vampiro/Velara, em vez de GIF por direção -- ver tools/pixellab_seq_to_hero_sheet.py)
    e agrupa os caminhos de frame por (animação, direção). Os caminhos dentro do
    JSON são relativos à pasta que CONTÉM o metadata.json.

    `state_index` escolhe o ESTADO do personagem (2026-09-19): um export de
    personagem com skin traz os dois estados lado a lado -- 0 é o herói base e
    1+ são as skins feitas com create_character_state. Ver
    docs/notas/arte__skins_heroi.md."""
    import json

    data = json.loads(meta_path.read_text())
    root = meta_path.parent
    states: list = data["states"]
    if not -len(states) <= state_index < len(states):
        raise IndexError(f"estado {state_index} não existe nesse export (tem {len(states)})")
    anims_raw: dict = states[state_index]["frames"]["animations"]
    found: dict[str, dict[str, list[Path]]] = {}
    for raw_anim, by_dir in anims_raw.items():
        anim = classify_animation(raw_anim)
        if anim is None:
            continue
        for raw_dir, frame_list in by_dir.items():
            direction = classify_direction(raw_dir)
            if direction is None:
                continue
            found.setdefault(anim, {})[direction] = [root / p for p in frame_list]
    return found


def load_png_frames(paths: list[Path]) -> list[Image.Image]:
    """Carrega uma sequência de PNG já-RGBA (um arquivo por frame) -- irmão de
    load_gif_frames() pra fontes que não são GIF."""
    return [Image.open(p).convert("RGBA") for p in paths]


def resolve_frame_size(sources: dict[str, AnimSource], override: int | None, bg_key=None) -> tuple[int, dict[str, dict[str, list[Image.Image]]]]:
    """Carrega todos os frames uma vez e devolve o frame_size a usar (o maior
    lado visto, ou o override) + o cache de frames já decodificados."""
    cache: dict[str, dict[str, list[Image.Image]]] = {}
    native = 0
    for anim, src in sources.items():
        cache[anim] = {}
        for direction, path in src.by_dir.items():
            frames = load_gif_frames(path, bg_key)
            cache[anim][direction] = frames
            for f in frames:
                native = max(native, f.width, f.height)
    frame_size = override if override else native
    if override and override < native:
        print(f"  ! --frame-size {override} é menor que o frame nativo ({native}px); a arte vai ser recortada")
    return frame_size, cache


def build_all(
    sources: dict[str, AnimSource],
    frame_size_override: int | None = None,
    mirror_side: bool = False,
    pad_mode: str = "last",
    bg_key: tuple[int, int, int] | None = None,
) -> tuple[int, dict[str, BuiltSheet]]:
    frame_size, cache = resolve_frame_size(sources, frame_size_override, bg_key)
    built: dict[str, BuiltSheet] = {}
    for anim, frames_by_dir in cache.items():
        built[anim] = build_sheet(anim, frames_by_dir, frame_size, mirror_side, pad_mode)
    return frame_size, built


def _res_path(png_path: Path) -> str:
    """Caminho res:// (relativo à pasta que tem project.godot)."""
    root = png_path.resolve()
    for parent in [root, *root.parents]:
        if (parent.parent / "project.godot").exists():
            return "res://" + str(root.relative_to(parent.parent)).replace("\\", "/")
    return "res://" + png_path.name


def render_gd_entry(prefix: str, out_dir: Path, frame_size: int, built: dict[str, BuiltSheet]) -> str:
    """Bloco pronto pra colar em scripts/data/hero_avatar_art.gd."""
    paths: dict[str, str] = {}
    counts: dict[str, int] = {}
    notes: list[str] = []
    for anim in CANONICAL_ANIMS:
        if anim in built:
            paths[anim] = _res_path(out_dir / f"{prefix}_{anim}.png")
            counts[anim] = built[anim].frame_count
        else:
            src = _ANIM_FALLBACK.get(anim, "walk")
            fb = src if src in built else next(iter(built), None)
            if fb is None:
                paths[anim] = f'res://... FALTA "{anim}"'
                counts[anim] = 1
            else:
                paths[anim] = _res_path(out_dir / f"{prefix}_{fb}.png")
                counts[anim] = built[fb].frame_count
                notes.append(f'"{anim}" ainda não foi gerada -- apontando pro fallback "{fb}". Gere no PixelLab e rode de novo.')

    def tex(anim: str) -> str:
        return f'preload("{paths[anim]}")'

    frames_lit = ", ".join(f'"{a}": {counts[a]}' for a in CANONICAL_ANIMS)
    entry = (
        f'\t"{prefix}": {{'
        f'"idle": {tex("idle")}, "walk": {tex("walk")}, '
        f'"attack": {tex("attack")}, "death": {tex("death")}, '
        f'"victory": {tex("victory")}, "stun": {tex("stun")}, '
        f'"frame_size": {frame_size}, "frames": {{{frames_lit}}}}},'
    )
    lines = ["", "  cole isto dentro de HERO_AVATAR_ART em scripts/data/hero_avatar_art.gd:", "", entry]
    if notes:
        lines += ["", "  atenção:"] + [f"    - {n}" for n in notes]
    return "\n".join(lines)
