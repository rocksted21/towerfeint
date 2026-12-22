# Notas de `scripts/rituals/ritual_progress.gd`

Blocos de comentario que sairam do codigo em 2026-09-09.
No `.gd` ficou uma linha de resumo e um ponteiro `## ver ...#ancora`;
aqui esta o texto COMPLETO, sem corte.

<a id="tower-complete-beat"></a>
## `_tower_complete_beat`

```
Contagem de torres concluídas NA BATIDA atual: a 1ª toca o som na hora, a
2ª/3ª da MESMA batida tocam 1s depois da anterior — "foram duas aqui neste
turno". Rastreado por batida (game.beat), não por tempo, pra não depender
de os dois heróis terminarem no mesmo frame exato.
```

<a id="available-gold"></a>
## `available_gold`

```
O herói pode chegar ANTES do inimigo sequer ter começado a canalizar
ali. Se a única razão da falha foi "ainda não achei o ritual" (não
ouro insuficiente, que já desiste sozinho dentro de
_try_resolve_interrupt), guarda a intenção viva pra tentar de novo toda
batida — sem o herói precisar andar de novo.
```

<a id="flush-pending-interrupts"></a>
## `_flush_pending_interrupts`

```
Interrupção pendente: o herói pode ter chegado ANTES do ritual inimigo
nascer ali. A tentativa fica viva e é varrida em dois momentos: na virada
(advance_projects) e no instante em que um ritual novo começa
(ritual_orders.start_project) — assim, com o herói já plantado do lado, o
ritual inimigo é cancelado no mesmo frame em que aparece.
```

<a id="bloco-4"></a>
## `bloco-4`

```
O segundo espaço é só memória do ritual abandonado: perde um estágio
por batida até zerar, MENOS quando foi empurrado pra pausa por uma
ordem de construir/evoluir (`_frozen_pause`) — aí fica intacto e volta
100% por "VOLTAR AO RITUAL".
```

<a id="bloco-5"></a>
## `bloco-5`

```
A encenação já disparou na CHEGADA e a dupla de tocando.tscn some
sozinha no próximo _start_beat. Aqui só libera o herói (fica
ocioso e volta pro cantinho). Ramo existe só pra não cair no
`else` de baixo, que é EXCLUSIVO do feint sobrevivido.
```

<a id="skeptic"></a>
## `skeptic`

```
Provocação espelhada: o blefe terminou sem ninguém cancelar — quem
não mordeu a isca ri agora. É o oposto do INTERROMPER acertando um
blefe: lá quem blefou ri de quem caiu; aqui quem NÃO caiu ri de
quem blefou.
```

<a id="bloco-7"></a>
## `bloco-7`

```
O CASTIGO DO BLEFE IGNORADO É O ATORDOAMENTO, espelho exato do
atordoamento de quem MORDE (ver _try_resolve_interrupt) — a caução
não é debitada, então não há o que devolver: o que o blefador
arriscou e perdeu foi a VIRADA.
```

<a id="ammo"></a>
## `ammo`

```
CARGA ANTES DE OURO: interromper não sai da carteira que constrói
torre (ver interrupt_charge_tuning.gd). O preço em ouro vem do sistema
de cargas, não de `project.cost` — entre o clique e a chegada do herói
podem ter passado viradas.
```

<a id="bitten-feint"></a>
## `bitten_feint`

```
BLEFE MORDIDO: era um feint, e quem cancelou gastou uma resposta de
verdade numa mentira. A carga muda de lado (ver
InterruptCharges.on_feint_bitten) — é isto que faz blefar bem virar
MUNIÇÃO em vez de só uma piada na cara do outro.
```

<a id="bloco-10"></a>
## `bloco-10`

```
O TROCO DO RITUAL CANCELADO (ver InterruptChargeTuning.cancel_refund_ratio):
sem ele a punição de quem é cancelado é o PREÇO DA TORRE, enquanto o
risco de quem cancela é fixo. Devolvendo o ouro, os dois lados apostam
a mesma coisa: uma virada contra uma virada. O BLEFE não devolve nada —
aquele ouro é a aposta de quem blefou.
─────────── A APOSTA ESPELHADA ───────────
A ficha na mesa é o custo do blefe, o preço da ação fingida (ver
scripts/match/feint_stake.gd). Quem mordeu PAGA essa ficha e o
blefador recebe a caução INTEIRA de volta, sem taxa — ele ganhou a
leitura. Antes, cancelar certo custava à vítima o preço da torre e
cancelar errado custava uma virada fixa; agora as duas jogadas pesam o mesmo.
```

<a id="bloco-11"></a>
## `bloco-11`

```
CANCELAR É APAGAR: o ritual morre, some da vaga ativa E da vaga de
pausa. Quem quiser aquela torre paga a ordem de novo e canaliza do
zero — os 30 de ouro do INTERROMPER compram o ritual inteiro, não meio
degrau de progresso (regra de degraus vale só pra quem DESISTE sozinho,
ver _abandon_project). Só a vaga que casou com o alvo: o inimigo pode
ter um ritual ATIVO num canto e outro PAUSADO em outro.
```

<a id="bloco-12"></a>
## `bloco-12`

```
MATA O ANEL/BARRA VIVOS DO INIMIGO NA HORA: o CastRing é um NÓ de cena e
quem o libera é o _process, que está parado (o congelamento dramático
começa no frame seguinte) — sem esta chamada sobreviviam DUAS barras na
tela.
```

<a id="abandon-project"></a>
## `_abandon_project`

```
Desistência voluntária do PRÓPRIO ritual. Chamado direto do botão
"DESISTIR DO RITUAL" no menu da torre — não é uma ordem, resolve na hora
igual o INTERROMPER quando o herói chega adjacente.
Sem reembolso: o ouro já saiu da carteira no clique que criou a ordem. A
penalidade é o próprio progresso: NÃO apaga o projeto — regra de degraus,
só dois: acima de 50% cai pra 50%, abaixo cai pra 0%, nunca proporcional.
O projeto sobrevive na vaga de pausa (mesmo caminho de "VOLTAR AO
RITUAL") — dimmed+pulsando no render avisa que está esperando.
Usa o `_peak_ratio` guardado por _project_progress_ratio (o MAIOR valor
que a barra já mostrou na tela) porque DESISTIR só resolve na virada do
turno, quando o pedaço "ao vivo" da barra já voltou a zero — sem isso o
jogador via a barra em ~99% e o cálculo nunca enxergava esse valor.
```

<a id="mentira-abandonada"></a>
## `mentira-abandonada` (2026-09-22)

```
UM BLEFE SÓ EXISTE ENQUANTO O HERÓI ESTÁ LÁ VENDENDO A MENTIRA.

Relato do usuário, de uma partida de verdade: "o outro player dá FEINT, eu
não mordo, ele vem e dá INTERROMPER no meu FEINT, ele é atordoado e a
construção dele não finaliza. Então no turno seguinte ele toma o stun, no
outro ele volta pra construção dele — que é um FEINT — e é atordoado de
novo". Uma leitura errada punindo duas vezes.

E ele mesmo achou o buraco maior: "o problema é se eu NÃO estivesse
blefando — ele abandona o blefe de última hora e cancela minha construção".
Era isso mesmo: `_heading_to_interrupt` CONGELA o progresso de quem sai pra
interromper (regra criada pra torre de verdade não morrer por um clique no
último tick), e o blefe herdava essa proteção. Resultado: a mentira virava
uma isca de graça, que dava pra converter em INTERROMPER a qualquer
momento, sem nunca pagar o preço de ter mentido.

A REGRA: se o herói não está mais ao lado do próprio blefe, ele cai AGORA,
com a mesma revelação e o mesmo atordoamento do blefe ignorado
(_reveal_ignored_feint). Não congela, não vai pra vaga de pausa, o herói
não volta. Vale pros dois lugares em que um ritual pode estar esperando: a
vaga ativa e a de pausa (esta última pega a desistência voluntária do
_abandon_project).

POR QUE ISSO CONSERTA O STUN DUPLO: os dois atordoamentos caem na MESMA
virada, e HeroStun usa maxi — nunca empilha. Quem morde o blefe alheio
enquanto blefava leva UMA virada de stun, não duas, e não sobra mentira
nenhuma pra ele voltar.

CASO QUE FICA EM ABERTO: o ULTIMATE também conta como "saiu" (o herói é
teleportado pra lane, ver hero_ultimate_system). O blefe dele cai revelado
e atordoado. É 1x por partida, então não dá pra usar como fuga — mas se
incomodar, a exceção entra no `elif` do feint em _advance_projects.

ONLINE: só o HOST roda _advance_projects. O que o cliente vê vem do
retrato — hero_taunts e o estado do HeroStun viajam; o andaime desabando é
efeito local do host, exatamente como já era no blefe ignorado normal
(padrão 2 da checklist do CLAUDE.md, pré-existente). NÃO TESTADO AO VIVO
em 2 máquinas.
```

<a id="ficha-do-rival"></a>
## `ficha-do-rival`

```
FICHA DO RIVAL (2026-09-23, ver BluffRecord e docs/notas/match__bluff_record.md).
Só MENTIRA conta (ele cortou a verdade: "as torres reais já estão no campo").
Dois pontos somam:

  _reveal_ignored_feint      blefe caiu sozinho — cobre também o ABANDONADO,
                             que passa por ela (_drop_abandoned_feint)
  _try_resolve_interrupt     blefe mordido, endurecido ou não

No _try_resolve_interrupt a soma fica logo depois de decidir `hardened`: dali
pra baixo os dois finais sempre devolvem true, então o golpe já resolveu o
blefe. Antes disso ainda há `return false` (sem carga, sem ouro, sem alvo).
Não há dupla contagem: a mentira endurecida fecha pelo _complete_project, mas
como obra real — não passa pelo _reveal_ignored_feint.

Só o HOST roda estas funções; o placar chega no cliente pelo retrato.
```
