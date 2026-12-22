#!/usr/bin/env python3
"""Gera web/shell.html — a casca HTML do export web (a tela que aparece
ENQUANTO o navegador baixa o jogo).

    python3 tools/web/build_shell.py

Por que existe: no export web, a barra que o jogador vê primeiro NÃO é do
jogo — é do carregador HTML da Godot baixando index.pck/index.wasm (200+ MB).
Nenhuma cena do projeto existe ainda nessa hora, então a tela de abertura
(scenes/ui/BootLoading.tscn) não tem como aparecer antes. A única forma de
essa primeira barra ter a cara do jogo é trocar a casca HTML.

A fonte do jogo (PressStart2P) vai EMBUTIDA em base64 aqui dentro: o .ttf
mora dentro do .pck, que é justamente o arquivo que ainda está baixando.

Depois de gerar, o arquivo é apontado em export_presets.cfg
(html/custom_html_shell="res://web/shell.html") — já está configurado.
Rode isto de novo só se mudar o texto/visual da casca ou a fonte.
"""
import base64
import pathlib

RAIZ = pathlib.Path(__file__).resolve().parents[2]
FONTE = RAIZ / "ui/fonts/PressStart2P-Regular.ttf"
SAIDA = RAIZ / "web/shell.html"

TEMPLATE = r"""<!DOCTYPE html>
<html lang="pt-BR">
<head>
	<meta charset="utf-8">
	<meta name="viewport" content="width=device-width, user-scalable=no, initial-scale=1.0">
	<title>$GODOT_PROJECT_NAME</title>
	<style>
@font-face {
	font-family: 'TowerFeintPixel';
	src: url(data:font/ttf;base64,__FONTE__) format('truetype');
	font-display: swap;
}
html, body, #canvas { margin: 0; padding: 0; border: 0; }
body {
	color: #f5f0e8;
	/* O MESMO roxo quase preto do fundo do jogo (UIKit.INK) e do boot splash
	   do motor — o jogador não vê corte de cor entre baixar e abrir. */
	background-color: #090615;
	overflow: hidden;
	touch-action: none;
}
#canvas { display: block; }
#canvas:focus { outline: none; }
#status {
	position: absolute; inset: 0;
	display: flex; flex-direction: column;
	justify-content: center; align-items: center;
	gap: 4vh;
	background-color: #090615;
	font-family: 'TowerFeintPixel', 'Courier New', monospace;
	text-align: center;
	padding: 0 5vw;
}
#brand {
	font-size: clamp(20px, 5.2vw, 40px);
	letter-spacing: 0.1em;
	text-shadow: 0 3px 0 rgba(0,0,0,0.95);
}
#brand .tower { color: #c9a8ff; }
#brand .feint { color: #54c9ff; }
#word {
	font-size: clamp(14px, 3.2vw, 26px);
	color: #f5f0e8;
	text-shadow: 0 3px 0 rgba(0,0,0,0.95);
}
#bar {
	width: min(86vw, 640px); height: 26px;
	border-radius: 13px;
	background: #05030c;
	box-shadow: inset 0 0 0 2px #3a1206, 0 0 14px rgba(255,122,42,0.18);
	overflow: hidden;
}
#fill {
	width: 0%; height: 100%;
	border-radius: 13px;
	background: linear-gradient(90deg, #b93c0c, #ff7a2a 60%, #ffd36b);
	box-shadow: 0 0 12px rgba(255,140,60,0.75);
	transition: width 0.25s linear;
}
/* Sem tamanho conhecido (servidor sem content-length): a barra vira um vaivém
   em vez de mentir uma porcentagem. */
#bar.indefinido #fill {
	width: 35%;
	animation: vaivem 1.1s ease-in-out infinite alternate;
}
@keyframes vaivem { from { margin-left: 0; } to { margin-left: 65%; } }
#pct {
	font-size: clamp(12px, 2.6vw, 20px);
	color: #ffd36b;
	text-shadow: 0 3px 0 rgba(0,0,0,0.95);
}
#status-notice {
	display: none;
	background-color: #3a1b24; border: 1px solid #9b3943; border-radius: 8px;
	color: #f5f0e8; font-family: 'Noto Sans', Arial, sans-serif;
	font-size: 16px; line-height: 1.35; padding: 1rem; margin: 0 1rem;
	max-width: 90vw;
}
	</style>
	<link id="-gd-engine-icon" rel="icon" type="image/png" href="index.icon.png" />
$GODOT_HEAD_INCLUDE
</head>
<body>
	<canvas id="canvas">Seu navegador não suporta canvas.</canvas>
	<noscript>Seu navegador não suporta JavaScript.</noscript>

	<div id="status">
		<div id="brand"><span class="tower">TOWER</span> <span class="feint">FEINT</span></div>
		<div id="word">BAIXANDO</div>
		<div id="bar" class="indefinido"><div id="fill"></div></div>
		<div id="pct"></div>
		<div id="status-notice"></div>
	</div>

	<script src="$GODOT_URL"></script>
	<script>
const GODOT_CONFIG = $GODOT_CONFIG;
const GODOT_THREADS_ENABLED = $GODOT_THREADS_ENABLED;
const engine = new Engine(GODOT_CONFIG);

(function () {
	const overlay = document.getElementById('status');
	const bar = document.getElementById('bar');
	const fill = document.getElementById('fill');
	const pct = document.getElementById('pct');
	const word = document.getElementById('word');
	const notice = document.getElementById('status-notice');
	let vivo = true;

	function mb(bytes) { return (bytes / 1048576).toFixed(0); }

	function progresso(atual, total) {
		if (total > 0) {
			bar.classList.remove('indefinido');
			const r = Math.max(0, Math.min(1, atual / total));
			fill.style.width = (r * 100).toFixed(1) + '%';
			pct.textContent = Math.round(r * 100) + '%  ' + mb(atual) + '/' + mb(total) + ' MB';
		} else {
			bar.classList.add('indefinido');
			pct.textContent = atual > 0 ? mb(atual) + ' MB' : '';
		}
	}

	function falhou(err) {
		console.error(err);
		let texto = 'Erro desconhecido.';
		if (err instanceof Error) { texto = err.message; } else if (typeof err === 'string') { texto = err; }
		bar.style.display = 'none';
		pct.style.display = 'none';
		word.textContent = 'DEU RUIM';
		notice.style.display = 'block';
		notice.textContent = texto;
		vivo = false;
	}

	const faltando = Engine.getMissingFeatures({ threads: GODOT_THREADS_ENABLED });
	if (faltando.length !== 0) {
		falhou('Este navegador não tem o que o jogo precisa:\n' + faltando.join('\n'));
	} else {
		engine.startGame({
			'onProgress': function (atual, total) { if (vivo) { progresso(atual, total); } },
		}).then(function () {
			// A partir daqui quem desenha é o jogo (scenes/ui/BootLoading.tscn),
			// no mesmo fundo — por isso a casca some sem transição nenhuma.
			overlay.remove();
			vivo = false;
		}, falhou);
	}
}());
	</script>
</body>
</html>
"""


def main() -> None:
	fonte_b64 = base64.b64encode(FONTE.read_bytes()).decode("ascii")
	SAIDA.parent.mkdir(parents=True, exist_ok=True)
	SAIDA.write_text(TEMPLATE.replace("__FONTE__", fonte_b64), encoding="utf-8")
	print("[shell] %s (%d KB)" % (SAIDA, SAIDA.stat().st_size / 1024))


if __name__ == "__main__":
	main()
