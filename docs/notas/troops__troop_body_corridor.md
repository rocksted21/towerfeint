# Notas de `scripts/troops/troop_body_corridor.gd`

<a id="cabecalho"></a>
## `cabecalho`

```
troop_body_corridor.gd — O CORREDOR DO CORPO (2026-09-17).
```

─── O PEDIDO ───
"Print 1 eu fiz somente uma torre nível 3 elite, saiu tipo 6 tropas. Na hora
do combate, olha o bololo, a muvuca da print 2 — não dá pra entender
absolutamente nada. Quando eu mandei fazer o sistema de combate 1x1 foi
exatamente pra isso: não virar essa montoeira de tropas."

─── O DIAGNÓSTICO ───
A regra do 1x1 estava certa (`engage_slots = 1`). Quem estragava a LEITURA era
a geometria, e o `wide_body_unlocked` era um dos três furos (os outros dois
estão em [[troops__troop_pathing]]#ima-de-alinhamento e
[[troops__troop_separation]]#metade-vizinha).

O corredor largo — a METADE inteira do campo em vez do trilho de ~24px — nasceu
pra tropa contornar uma briga. Só que ele era **porta só de ida**: quem abria
uma vez nunca mais voltava pro trilho. E quem abria era a própria separação
(`TroopSeparation.apply`), no primeiro encostão de 1px entre dois corpos — o
que acontece no segundo em que a leva nasce, com os corpos colados no berço.

Resultado: em poucos segundos a leva inteira andava solta na metade, o
sub-trilho que a torre alterna a cada reforço (ver [[troops__march_band]]
#sub-trilho) deixava de existir, e o ímã de alinhamento tinha campo livre pra
colar todo mundo na mesma altura.

─── A REGRA ───
O corredor virou **empréstimo com prazo**. `open()` carimba
`wide_body_until = animation_clock + open_seconds` e é renovado enquanto a
manobra durar. Vencido o prazo, quem encolhe de volta é o **limite**, não a
tropa: `bounds()` devolve um intervalo que aperta a `return_rows_per_second`
até virar o trilho, e a tropa é reconduzida pela borda — sem teleporte. No
instante em que o intervalo iguala o trilho, o corredor **fecha sozinho** e a
chave some do dicionário.

Duas guardas que mudaram junto:

- **A separação só PEDE o corredor quando precisa** (`TroopSeparation.apply`):
  ela tenta o empurrão dentro do trilho primeiro; só se o trilho barrar o
  movimento é que abre. Antes, qualquer encostão abria.
- **Quem está desviando conserva o corredor inteiro** (`TroopBandLock.
  clamp_to_home`, ramo `dodge_band`): o prazo só começa a valer depois que a
  manobra acaba, senão o limite apertaria no meio da ultrapassagem.

─── REDE ───
`wide_body_until` substituiu `wide_body_unlocked` no dicionário da tropa —
mesma posição no retrato, mesmo custo, uma chave e não duas. É um instante de
`animation_clock`, igual a `charge_until`/`attack_impact_at`, que já viajam.
`enabled = false` carimba `NEVER_SECONDS` (1e9) e **não** `INF`: INF não
sobrevive ao `_sanitize`/`_quantize` do NetMatch.

─── KNOBS ───
`res://tuning/troop_body_corridor_tuning.tres`. `enabled = false` devolve a
porta só de ida de antes. `open_seconds` mais alto deixa a manobra mais longa;
`return_rows_per_second` mais alto recolhe a tropa pro trilho mais rápido.
