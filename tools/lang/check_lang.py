#!/usr/bin/env python3
"""Confere scripts/ui/lang/lang_en.gd: o ingles NUNCA passa do numero de
caracteres do portugues (a tela inteira foi medida no PT), os buracos
%d/%s/{n} batem na mesma ordem e nao ha chave repetida.

Rodar da raiz do projeto:  python3 tools/lang/check_lang.py
"""
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TABLE = os.path.join(ROOT, "scripts", "ui", "lang", "lang_en.gd")
ROW = re.compile(r'^\t"((?:[^"\\]|\\.)*)": "((?:[^"\\]|\\.)*)",$')
SLOT = re.compile(r"%[-+0-9.]*[dsfi]|\{[a-z_]+\}")


def unescape(text):
    return text.replace("\\n", "\n").replace("\\t", "\t").replace('\\"', '"')


def main():
    problems = 0
    seen = {}
    rows = 0
    with open(TABLE, encoding="utf-8") as handle:
        for number, line in enumerate(handle, 1):
            match = ROW.match(line.rstrip("\n"))
            if not match:
                continue
            rows += 1
            pt, en = match.group(1), match.group(2)
            if pt in seen:
                print(f"linha {number}: chave repetida (1a vez na linha {seen[pt]}): {pt}")
                problems += 1
            seen[pt] = number
            p, e = unescape(pt), unescape(en)
            if len(e) > len(p):
                print(f"linha {number}: {len(e)} > {len(p)} letras  |  {pt}  ->  {en}")
                problems += 1
            p_lines, e_lines = p.split("\n"), e.split("\n")
            if len(p_lines) == len(e_lines) and len(p_lines) > 1:
                for a, b in zip(p_lines, e_lines):
                    if len(b) > len(a):
                        print(f"linha {number}: a linha '{b}' passa de '{a}'")
                        problems += 1
            if SLOT.findall(p) != SLOT.findall(e):
                print(f"linha {number}: buracos diferentes  |  {pt}  ->  {en}")
                problems += 1
    print(f"{rows} textos, {problems} problema(s)")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
