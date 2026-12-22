# web_text_field.gd

## cabecalho

2026-09-24. No build web, tocar no campo de e-mail/senha não abria o teclado
(iPhone e Android, com ou sem `html/experimental_virtual_keyboard`): o Godot
foca o input escondido um quadro depois do toque, fora do gesto do usuário, e
o navegador do celular recusa o teclado. A tela ficava parada.

No web o campo perde o foco do Godot (`FOCUS_NONE`) e o toque abre
`window.prompt` — a caixa nativa sempre traz o teclado. Senha aparece em texto
na caixa (limite do prompt). APK/EXE não mudam.

Ligado em: email_prompt (_campo), online_name_prompt, lobby_layout (_field).
Campo novo de texto: chamar `WebTextField.wire(campo, "RÓTULO")`.
