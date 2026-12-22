extends Node
## screen_wake.gd — autoload (ver project.godot [autoload]).
## Mantém a tela do celular acesa enquanto o jogo roda.
## ver docs/notas/ui__screen_wake.md#cabecalho

## Trecho injetado uma vez no navegador. Só existe na build web; no APK e no
## desktop quem resolve é o DisplayServer.
const _WEB_WAKE_JS := """
(function(){
	if (window.__tfWakeLock) { return; }
	window.__tfWakeLock = true;
	var sentinel = null;
	function pedir(){
		if (!('wakeLock' in navigator)) { return; }
		if (document.visibilityState !== 'visible') { return; }
		if (sentinel !== null) { return; }
		navigator.wakeLock.request('screen').then(function(s){
			sentinel = s;
			s.addEventListener('release', function(){ sentinel = null; });
		}).catch(function(){});
	}
	document.addEventListener('visibilitychange', function(){
		if (document.visibilityState === 'visible') { pedir(); }
	});
	// Alguns navegadores só liberam a trava depois de um toque: pedir de novo
	// no primeiro toque/clique não custa nada e cobre esse caso.
	document.addEventListener('touchend', pedir);
	document.addEventListener('click', pedir);
	pedir();
})();
"""

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.has_feature("web"):
		# No navegador screen_set_keep_on não faz nada (e ainda avisa no
		# console); quem segura a tela ali é a Screen Wake Lock API.
		JavaScriptBridge.eval(_WEB_WAKE_JS, true)
	else:
		DisplayServer.screen_set_keep_on(true)
