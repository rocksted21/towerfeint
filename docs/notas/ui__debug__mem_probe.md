# Notas de `scripts/ui/debug/mem_probe.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="cabecalho"></a>
## `cabecalho`

```
Sonda de memória pra caçar o leak que recarrega a aba no celular entre 3 e
6 min de partida (ver o problema do build web / ARRAY_BUFFER_ALLOCATION).

Não muda nada do jogo: só lê os contadores do Performance e do OS e
desenha num canto. O que interessa é QUAL número sobe sem parar enquanto a
partida corre parada (deixe o jogo aberto sem tocar e olhe):

 - OBJETOS / NÓS / ÓRFÃOS subindo  -> nó instanciado e nunca liberado
   (queue_free faltando). ÓRFÃOS > 0 e crescendo é o sintoma mais limpo.
 - TEX MB subindo  -> textura/imagem criada em runtime a cada frame/batida
   (ImageTexture.create_from_image, GradientTexture nova, Viewport).
 - STATIC MB subindo sozinho  -> Array/Dictionary que só faz append
   (histórico, log de evento, fila de retrato do online).
 - Nada sobe mas a aba morre  -> teto do browser mesmo: a correção é
   textura comprimida no mobile + renderer gl_compatibility no web.

Liga/desliga na tela de OPÇÕES ("SONDA DE MEMÓRIA (DEBUG)"). A escolha
fica salva em user://debug_settings.cfg. Nasce DESLIGADA.

Registrada como autoload "MemProbe" (ver project.godot [autoload]). Tirar
do autoload + tirar a linha das opções quando o leak for resolvido — é
ferramenta de obra, não parte do jogo.
```
