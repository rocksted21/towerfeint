# Notas de `scripts/heroes/hero_skill_fuse.gd`

<a id="cabecalho"></a>
## `cabecalho`

FUSÃO da Lumali (2026-09-28): a skill procura pelo mapa inteiro e engole uma
única slime aliada. A busca ignora a tropa do slot `especial` e as duas células
junto ao núcleo inimigo.

- Prioridade global: procura uma slime de nível 1; se não houver nenhuma,
  procura nível 2; se também não houver, procura nível 3.
- A slime engolida volta um nível acima: 1 para 2 ou 2 para 3, com 75% da vida
  máxima do novo nível. Uma slime de nível 3 volta como nível 3 com a vida cheia.
- A busca percorre todas as lanes e escolhe a slime elegível mais próxima da
  Lumali. Se não houver uma slime elegível em uma região, ela pode ir buscá-la
  em outra lane.
- A slime engolida sai do campo sem morrer, sem corpo e sem dar ouro ao rival.
  Se a skill for interrompida depois de engolir, ela volta no nível e com a
  vida que tinha antes.
- A slime cuspida também cresce pela skill. O tamanho muda quando a gosma chega;
  a gosma conserva o aumento visual próprio da fusão comum.
- Se o alvo desaparecer antes de ser engolido, a Lumali procura outra slime
  pela mesma prioridade. O tempo de viagem tem limite
  (`fuse_travel_timeout_seconds`).
- Se o uso for recusado, o motivo aparece como aviso junto à Lumali; o aviso
  mostra quantas slimes aliadas elegíveis há de cada nível.
- Rede: `fuse_ids` contém o net_id do alvo e marca essa slime no cliente; vida
  e nível vêm no retrato; a gosma usa `record_ultimate_travel`, como a fusão
  comum. Ainda não validado em duas máquinas.

<a id="visual"></a>
## Visual

Indo: um anel verde sob a slime escolhida (`hero_fuse_marks.gd`, Kenney
`circle_03`). Engolindo e cuspindo: a gosma da fusão (`SlimeFusionBlob.tscn`).
A slime cuspida incha e cresce. A Lumali ainda usa a pose de golpe durante a
conjuração.

## `progressao` — 2026-10-01

A regra atual está em `heroes__hero_skill_progression.md`. Nv1 permite fonte
nv1, nv2 permite nv1/2, nv3 inclui cura da fonte nv3. Nv4 inclui especial e
retornos com 100% HP. Fonte comum promovida continua com 75% antes do nv4.
Escolha de lane restringe a busca; pedido automático ainda pode buscar global.

## `retarget`

Quando o alvo morre, muda de time, sai do campo ou deixa de ser elegível,
Lumali busca outro. Busca/existência a cada 0,5 s; espera 3 s por novo alvo
antes de voltar. O prazo total não reinicia. A descida troca de destino a
partir da posição atual. Marca do cliente troca pelo novo `fuse_ids`.

A busca também alcança substitutos atrás da Lumali: durante a aproximação,
ela pode dar o passo de volta em X. A marcha comum só avança, então o passo
contrário é feito pelo módulo da Fusão, sem duplicar a velocidade para frente.
