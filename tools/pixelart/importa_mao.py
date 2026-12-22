#!/usr/bin/env python3
"""Baixa uma animacao do PixelLab, passa o despixellab e monta o SpriteFrames.

Usado pelas maos da Torre Infernal de Alcance (os tres niveis). A mao olha pro
CENTRO da torre, entao a direcao baixada e a `east` — a cena espelha com
flip_h pra ter a mao da direita, ver scenes/torres/Torre_Infernal_Alcance*.tscn.

Nota: docs/notas/arte__despixellab.md
"""
import json
import sys
import urllib.request
from pathlib import Path

sys.path.insert(0, str(Path(__file__).parent))
from despixellab import tratar, medir

RAIZ = Path(__file__).resolve().parents[2]
VELOCIDADE = {"idle": 10.0, "attack": 20.0}
LOOP = {"idle": 1, "attack": 0}


def baixa(url, destino):
    # O Backblaze devolve 403 pro user-agent padrao do urllib.
    destino.parent.mkdir(parents=True, exist_ok=True)
    pedido = urllib.request.Request(url, headers={"User-Agent": "curl/8.0"})
    with urllib.request.urlopen(pedido) as r:
        destino.write_bytes(r.read())


def importa(pasta_destino, animacoes, direcao="east"):
    """`animacoes` e {nome: [url, ...]} na ordem dos frames."""
    pasta = RAIZ / pasta_destino
    relatorio = []
    for nome, urls in animacoes.items():
        for i, url in enumerate(urls):
            alvo = pasta / f"{direcao}_animations" / nome / f"{i:02d}.png"
            baixa(url, alvo)
            antes = medir(alvo)
            tratar(alvo, alvo)
            relatorio.append((nome, i, antes, medir(alvo)))
    escreve_spriteframes(pasta, animacoes, direcao)
    return relatorio


def escreve_spriteframes(pasta, animacoes, direcao):
    rel = pasta.relative_to(RAIZ).as_posix()
    linhas = ['[gd_resource type="SpriteFrames" format=3]', ""]
    ids = {}
    n = 0
    for nome, urls in animacoes.items():
        ids[nome] = []
        for i in range(len(urls)):
            n += 1
            ids[nome].append(n)
            caminho = f"res://{rel}/{direcao}_animations/{nome}/{i:02d}.png"
            linhas.append(f'[ext_resource type="Texture2D" path="{caminho}" id="frame_{n}"]')
    linhas += ["", "[resource]"]
    blocos = []
    for nome in animacoes:
        frames = ",\n".join(
            f'{{"duration": 1.0, "texture": ExtResource("frame_{i}")}}' for i in ids[nome]
        )
        blocos.append(
            '{\n"frames": [\n%s\n],\n"loop": %d,\n"name": &"%s",\n"speed": %.1f}'
            % (frames, LOOP.get(nome, 1), nome, VELOCIDADE.get(nome, 10.0))
        )
    linhas.append("animations = [" + ", ".join(blocos) + "]")
    destino = pasta / f"{direcao}_animations.tres"
    destino.write_text("\n".join(linhas) + "\n")
    return destino


if __name__ == "__main__":
    # Recebe um JSON {"pasta": ..., "animacoes": {"idle": [urls], "attack": [urls]}}
    dados = json.load(open(sys.argv[1]))
    for nome, i, antes, depois in importa(dados["pasta"], dados["animacoes"]):
        print(f"{nome}/{i:02d}: {antes[0]} cores {antes[1]:.0f}% preto -> {depois[0]} cores {depois[1]:.0f}%")
