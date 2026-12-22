"""Baixa os N quadros de um job reduce_colors do PixelLab pra <pasta>/<i>.png.
uso: python3 tools/baixa_reduce_pixellab.py <pasta> <job_id> [n=18]"""
import os, sys, urllib.request
pasta, job = sys.argv[1:3]; n = int(sys.argv[3]) if len(sys.argv) > 3 else 18
os.makedirs(pasta, exist_ok=True)
for i in range(n):
    req = urllib.request.Request(f'https://api.pixellab.ai/mcp/images/{job}/download?index={i}', headers={'User-Agent': 'Mozilla/5.0'})
    open(f'{pasta}/{i}.png', 'wb').write(urllib.request.urlopen(req).read())
print('ok', n)
