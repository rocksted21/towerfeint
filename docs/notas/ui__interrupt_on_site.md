# Notas de `scripts/ui/interrupt_on_site.gd`

<a id="cabecalho"></a>
## `cabecalho`

Pedido (2026-09-27): "vamos tirar o botão da dock... aparecendo em cima da
torre quando o inimigo estiver construindo, e somente quando construindo;
quando a torre estiver sendo evoluída não precisa, aí usamos o ATACAR".

- O INTERROMPER do canto direito some (`BoardRing.interrupt_moved()`, lido em
  `match_ui_hud.gd`); só com o anel ligado, então a AULA (dock antiga) não muda.
- Em cima da obra inimiga do tipo `tower` (construção nova) ou `upgrade`
  (evolução) aparece o mesmo botão (ícone do interromper, preço em mana =
  `interrupt_cost`). Outros rituais não mostram o botão no local.
- Toque = `OrderPlanning._interrupt_now()`: todas as regras de sempre (mana,
  blefe, herói ocupado, cliente online pede ao host). O botão só aparece quando
  há mana suficiente para pagar o custo configurado (hoje, 4 pips); também
  aparece apagado enquanto o herói está ocupado. Atualiza sozinho (20 Hz).
- No cliente online, a mana vermelha usada para mostrar/esconder o botão vem dos
  snapshots do host; o host confere o custo de novo ao receber o pedido.
- Mata o clique errado: o botão só existe onde a obra está, longe dos outros.
- Chave: `tuning/hero_skill_tuning.tres -> interrupt_on_site` (false = botão do canto).
- Furos: `TurnPhaseDock`/guia do tutorial ainda apontam pro botão do canto; a aula
  usa a dock antiga, então segue funcionando. Backup:
  `../backups/skill-e-interromper-na-obra-2026-09-27/`. Não conferido rodando.

<a id="evolucao"></a>
## Evolução também pode ser interrompida (2026-09-28)

Pedido: voltar a permitir que jogadores interrompam upgrades, depois de notar que
a IA já interrompia as evoluções do jogador e que essa interação era interessante.
O botão sobre o alvo agora aparece para projetos `tower` e `upgrade`; o toque
continua chamando `OrderPlanning._interrupt_now()`, que usa o mesmo fluxo e custo
de carga/ouro para cancelar ambos.

<a id="rotulo"></a>
## Rótulo escrito (2026-09-27)

Pedido: "quero que apareça escrito também, igual no botão". A palavra INTERROMPER
(`Lang.t`, fonte pixel 16, contorno escuro) fica acima do botão; o preço em mana
segue embaixo. O botão é de 1 toque: aparece durante a CONSTRUÇÃO ou EVOLUÇÃO
inimiga e o toque já interrompe, sem tocar na torre (`OrderPlanning._interrupt_now`).

## mao-de-cartas

2026-09-28: com a MÃO DE CARTAS o botão em cima da obra sumia (carta ROMPER).
2026-09-29: VOLTOU — o ROMPER saiu das cartas e mora aqui de novo. Só dorme se
"interrupt" entrar em `left_cards`/`right_cards` (`CardHand.owns`).
