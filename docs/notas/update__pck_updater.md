# Notas — atualização direta do Android (PckUpdater)

<a id="cabecalho"></a>
## `cabecalho`

```
2026-09-26. Motivo: cada ajuste custava desinstalar, subir AAB, esperar a Play
processar e limpar cache. Agora o AAB é um "casco" instalado uma vez e o jogo
se atualiza sozinho ao abrir.

FLUXO
  build_patch.sh  -> exporta só o .pck (preset Android, clone), pica em partes
                     de 20 MB em site/atualizacao/ + version.json
                     {patch_id, version, size, sha256, parts[]}
  deploy manual   -> arrastar site/ no Worker "baitgames"
  no celular      -> boot_loading.gd chama PckUpdater.run() antes do título:
                     1) pacote guardado (user://update/patch.pck) mais novo
                        que o rodando? reabre o app com `--main-pack`
                     2) senão, version.json mais novo? baixa, confere
                        tamanho + sha256, guarda e reabre.

O ID é `application/config/patch_id` (yymmddHHMM), carimbado SÓ no clone por
build_patch.sh e build_aab.sh. Projeto vivo não tem = 0.

POR QUE PACOTE INTEIRO E REABRIR: os 20 autoloads nascem do pacote velho antes
de qualquer script; load_resource_pack deixaria autoload velho. `--main-pack`
troca o projeto todo. Custo: cada atualização baixa o pck inteiro.

REABRIR (Android): Intent do launcher + extra `command_line_params`
(GodotActivity lê isso) + startActivity + OS.kill. Via AndroidRuntime (JNI do
GDScript). NÃO TESTADO NO APARELHO ao escrever — primeira coisa a validar.

TRAVAS
  - MAX_TRIES=2 reaberturas sem o id subir: larga o pacote e grava
    `broken_id` (não baixa de novo o mesmo em loop).
  - AAB novo com patch_id maior que o guardado: o guardado é apagado.
  - Sem internet / erro / sha errado: segue com o jogo que está.
  - Disco: pico ~2x o pck (tmp + pacote velho até o rename).

SÓ ANDROID. Web (/jogar) não usa: o navegador já baixa o pck do site a cada
abertura; atualizar lá = build_web.sh + deploy.
NÃO cobre: plugin, permissão, versão do Godot, ícone -> AAB novo.
Política da Play sobre código baixado: ok pra playtest; na versão de loja,
tirar a chamada de PckUpdater em boot_loading.gd e subir AAB normal.
```

## pc
2026-09-26: Windows e Mac exportados usam o MESMO pacote (`patch.pck.parteNN`
+ `version.json` da Release do GitHub). Reabertura = `OS.create_instance(["--main-pack", <user://update/patch.pck>])`
+ `quit()`. O `.exe`/`.dmg` viram casco: só se baixa de novo quando muda
Godot/plugin/ícone. O pacote sai do preset Android (`--export-pack "Android"`);
as ~14 texturas com compressão VRAM vão em ETC2/ASTC — Mac M1+ lê nativo, PC
Windows depende do motor descomprimir. Se no Windows alguma textura sumir,
suspeitar disso primeiro. NÃO testado em máquina ainda.

## cancelar
2026-09-26: a barra mostra "12 / 104 MB" (bytes de rede, as partes gzip) e o
LoadingPanel ganha CANCELAR (`set_cancel`). Cancelou = `_cancelled` corta o
HTTPRequest, apaga o .tmp e o jogo abre na versão que já tem; na próxima
abertura pergunta de novo.

## patch-loader
2026-09-26: `--main-pack` NÃO funciona com o Godot oficial ("compiled without
support for path overrides. Aborting." — templates vêm com
disable_path_overrides). Todo o esquema de reabrir apontando pro pacote estava
morto (Mac medido; Android certamente igual).
Troca: `patch_loader.gd` é o 1º autoload (injetado só no CLONE pelo
`garante_patch_loader.py` nos build_*.sh). No `_init` chama
`PckUpdater.apply_cached()` → `load_resource_pack(patch, true)` antes dos
outros autoloads carregarem. Id/versão do pacote carimbados em runtime no
ProjectSettings (o project.binary em uso é o do casco).
Depois de baixar, o app só reabre do zero (Android: intent sem extra; PC:
`OS.create_instance([])`).
LIMITE: autoload/class_name/plugin/ajuste de projeto novos exigem casco novo.
Testado no Mac (casco 0.1.48 + pacote 0.1.49): abre, monta, chega no título.
