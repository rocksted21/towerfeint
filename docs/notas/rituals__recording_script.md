# rituals/recording_script.gd

<a id="cabecalho"></a>
## ROTEIRO DE GRAVAÇÃO (2026-09-26)

Feito pro primeiro vídeo de divulgação ("Toda guerra é baseada no engano").
O roteiro que ele pediu, jogando contra a IA:

1. Viradas 1-13: a IA constrói normal, ele espelha na mesma lane; ninguém força
   a morte de ninguém. A IA **nunca cancela** e **não blefa** (blefe dela na tela
   confunde o vídeo e, de pé, trava o INTERROMPER dela pelo FeintLock).
2. Virada 14: ele constrói de verdade, a IA morde, a torre cai.
3. Virada 15: ele blefa, a IA morde de novo, FEINT, a mentira endurece e a torre
   sobe na hora ([[feint_hardening]]).

A partir de `first_bite_beat` ela morde UM ritual azul por virada, real ou
blefe. Se a tomada der errado, a virada seguinte é a segunda chance (até a 20).

Como morde: espera `bite_delay_seconds` de jogo com o ritual azul à vista, manda
o herói (mesma receita de carga e ouro da mordida da aula,
`TeachingPuppet.forced_bite`) e, se ele não chegar em `fallback_seconds`,
resolve na marra com `skip_reach`. Tempo contado em delta: pausa e congelamento
não gastam.

**Como liga:**
- APK: `GRAVACAO=1 ./build_apk.sh apk/TowerFeint-gravacao.apk` põe a feature
  `gravacao` no preset do clone. Esse APK também não se atualiza por PCK
  (`PckUpdater._can_update`), senão o pacote publicado apagaria o roteiro.
- Mac: Opções → DEBUG → ROTEIRO GRAVAÇÃO (ensaio).

Nunca vale no online nem na primeira partida guiada. Fica fora de
`MatchDebug.any_active()` de propósito: o aviso de "partida não vale" apareceria
no vídeo.

**Onde encosta:** `AIInterruptWatch.tick` entrega a virada pro roteiro;
`AIBrain._add_interrupt_options` e `_add_feint_options` saem cedo.
