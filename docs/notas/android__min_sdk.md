# Notas — a versão mínima de Android do pacote

<a id="cabecalho"></a>
## `cabecalho`

```
2026-09-20. O pacote de 19/09 rodava de Android 7 pra cima. O primeiro pacote
com o plugin do Google (login) saiu exigindo Android 10 — o LG G6 (Android 9)
passou a dizer "este app não é mais compatível com seu dispositivo" na Play.

O CULPADO NÃO ERA O PLUGIN. Conferido um por um:
  androidx.credentials 1.3.0 .................. pede Android 5
  credentials-play-services-auth 1.3.0 ........ pede Android 5
  googleid 1.1.1 .............................. pede Android 5
  GodotGoogleSignIn-release.aar ............... pede Android 7

O relatório de junção de manifesto (build/outputs/logs/
manifest-merger-standard-release-report.txt) mostrou `android:minSdkVersion
INJECTED`, ou seja: quem escolheu 29 foi o BUILD, não uma biblioteca. Some com
o campo vazio: `gradle_build/min_sdk=""` no preset faz o Godot injetar o
default dele, que com build gradle não é o 24 de `android/build/config.gradle`.

CONSERTO: carimbar `gradle_build/min_sdk="24"` no preset. Está feito nos dois
scripts de export (`build_aab.sh` e o de APK) — eles patcham o preset do CLONE,
o preset do projeto continua vazio.

COMO CONFERIR, sempre, antes de subir:
    aapt2 dump badging <pacote> | grep minSdkVersion
Tem que dizer 24. Se disser 29, celular velho some da loja sem aviso.
```
