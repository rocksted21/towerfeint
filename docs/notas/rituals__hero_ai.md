# IA dos cinco heróis — 2026-10-01

Pedido: uma IA própria para Velara, Zarak, Gorlas, Lumali e Vossan; pequenas
diferenças entre partidas, percepção de ataques repetidos às torres e escolha
entre defender, vender uma torre ameaçada ou apostar na vitória pelo ataque.

## Entrada e módulos

- `RitualAI.hero_ai` possui um `hero_ai_director.gd` por partida. A política
  é criada no primeiro uso, depois de os sistemas da partida existirem.
- `LiveOrders` entrega a decisão inteira ao diretor nos cinco heróis.
  Skill, ULT, ataque e obra disputam prioridade; não há skill por sorteio
  antes de todas as outras ações.
- `hero_ai_board.gd`: uma varredura linear das tropas a cada 0,5s, seguida da
  leitura das torres. Resume nível, vida, concentração e pressão por faixa.
  Não escreve na tropa nem aplica `TroopBandLock.home` em consultas.
- `hero_ai_memory.gd`: registra início dos ataques visíveis, perda de vida
  e queda de torre; a memória enfraquece ao longo de 40s de jogo. Guarda
  também quais células estão sendo perseguidas, para variar a reconstrução.
- `hero_ai_build.gd`: alternativas de construção, evolução e venda;
  considera o plano do herói, a lane, caixa, footprint e regras de venda.
- `hero_ai_policy.gd`: contrato compartilhado; cinco arquivos específicos
  contêm os pesos das builds e o valor de usar cada skill.
- `tuning/hero_ai_tuning.tres`: chave global, intervalo de observação,
  memória, duração das posturas, reação, variação e salvaguardas de venda.

## Variação e reação

Cada partida sorteia uma das três variações do herói e uma tolerância a risco.
A variação permanece na partida: altera quantidade de torres pretendida,
arquétipos, prioridades de evolução e variantes de tropas. Posições de torre
têm pequenas preferências sorteadas, respeitando o espaço permitido.

A postura dura aproximadamente 24s: desenvolver, pressionar, defender ou
apostar na chegada ao núcleo rival. Ataques repetidos, perigo no núcleo e
uma oportunidade clara de finalizar podem mudar a postura antes desse prazo.
O sorteio da jogada se restringe às notas próximas da melhor opção. Em
emergências a margem extra desaparece. Há uma perturbação pequena de 5%
nas notas, sem escolher aleatoriamente em toda a lista de ações.

Pressão nas torres aumenta a chance de defesa e a reserva de mana. A defesa
é avaliada durante o aviso/caminhada do atacante, com reação de 0,4–1,2s,
para caber no prazo de `TowerGuard`; o caminho antigo esperava `hitting`.
A rolagem de defesa é estável por ataque, podendo ser superada pela gravidade
crescente. Torre que cai na próxima pancada e poucas torres recebem prioridade.
Uma corrida viável ao núcleo pode gastar a reserva no ataque.

A venda passa por `TowerSell.can_sell`: a torre marcada continua bloqueada
até a pancada. Só oferece torres feridas (até 55% de vida) com histórico de
pressão, mantendo pelo menos duas outras construídas. Não vende a única
defesa de uma lane sob pressão. Espaça vendas por 25s e exige caixa para
reconstruir após o reembolso. Venda não gera mana.

## Velara

Arquivo: `hero_ai/velara_ai.gd`. Sustenta a frente com RAPIDA e DISTÂNCIA;
varia entre cobertura defensiva, elite de avanço e suporte entre lanes.
Avalia o alvo que o ENCANTO realmente escolherá: maior vida, desempate por
avanço. Dá valor a uma tropa forte perto do núcleo e evita alvo quase morto,
salvo perigo urgente. Respeita o teto de nível e especial só no nv4.

## Zarak

Arquivo: `hero_ai/zarak_ai.gd`. Desenvolvimento concentrado em duas ou três
torres. Duas variações priorizam RAPIDA nv3 (muralha/pólvora); a terceira
prioriza DISTÂNCIA e aproveita a leva completa no nv4. O nível do herói
filtra os reforços que podem ser chamados. No nv4 a quantidade da leva
eleva o valor da skill. Reforça uma frente em disputa; reduz o valor de
chamar ainda mais corpos numa lane já muito superior. Não há novo teto de
usos. Mantém a regra existente de reta final e a condição configurada de
tropa inimiga em campo.

## Gorlas

Arquivo: `hero_ai/gorlas_ai.gd`. Desenvolve mais fontes de tropas e combina
frente resistente, cobertura e variantes de quantidade. TAMBOR ganha valor
com duas ou mais tropas elegíveis próximas na mesma região, com inimigos
para enfrentar. A concentração é estimada por bins de posição, sem criar
um laço de todos os pares de tropas. DEF 20% e progressão da skill seguem
os valores aprovados.

## Lumali

Arquivo: `hero_ai/lumali_ai.gd`. Mantém fontes de slimes pequenas para
promoção, alternando uma build mais resistente, mais ofensiva ou mais
numerosa. Avalia a prioridade real da FUSÃO (menor nível, depois proximidade),
evita fonte quase morta e slime já chegando ao núcleo rival. Só valoriza
cura de nv3 quando ela perdeu vida suficiente. Especial e cura ampliada
entram no nv4. A busca por outra slime quando o alvo morre continua no
módulo existente da skill.

## Vossan

Arquivo: `hero_ai/vossan_ai.gd`. Concentra evolução em AREA/elite e prepara
uma especial para o nv4; varia entre fortaleza, avanço e suporte à elite.
Avalia a aliada que MÁRTIR selecionará (nível, vida, avanço), antes de uma
luta em que a ressurreição terá uso. Não oferece a skill numa tropa já
abençoada/ressuscitada, quase morta ou prestes a pontuar sem resistência.

## Regras preservadas e conferência

- Usa as mesmas APIs de skill, ULT, mana, ouro, defesa e venda do jogador.
  Não ganha recursos, níveis, velocidade ou informação de ordens secretas.
- A carta da skill continua com um toque; a carta do ULT pede a lane.
  A IA escolhe a faixa internamente com o
  protocolo já existente. `RitualOrders` repassa `band` ao ULT; ausência da
  chave conserva o alvo automático original.
- Online humano, aula, heróis sem estas cinco skills e modos específicos
  de DEBUG continuam na cadeia anterior. A chave `enabled=false` desliga
  esta estratégia e restaura a escolha anterior.
- Fácil usa as mesmas identidades de build com menor prioridade da skill.
  Eventos usam a avaliação existente; blefes seguem a dificuldade Difícil
  e só são considerados fora da defesa urgente. O observador de INTERROMPER
  existente continua responsável pela reação a rituais.
- Código e consultas revistos; compilação isolada de 16 scripts, 0 erros
  de GDScript. Registro em `work/ia-cinco-herois-2026-10-01/compilacao.log`. Nenhuma
  partida, teste visual, bancada de gameplay ou medição no celular executada
  neste pedido. Força e diversidade prática ainda precisam de partidas.

Backup: `../backups/ia-cinco-herois-2026-10-01/`.

## Economia e exposição — 2026-10-02

Os cinco planos agora arbitram +MANA, +OURO, mina e jogadas militares juntos.
A injeção de mina e punição antes do diretor fica somente na cadeia legada.

- `hero_ai_economy.gd`: meditação cedo, após uma torre e quando o rival não
  consegue aproveitar a exposição; mineração para completar o orçamento,
  com reserva de mana; minas e evoluções pelo retorno incremental antes do
  limite real de viradas. Ganância e ritmo variam uma vez por partida.
- `hero_ai_exposure.gd`: estima aviso + caminho até o destino real + carga
  e compara com o último instante de clicar DEFENDER. A janela também
  considera a mana enchendo antes dos 10s, pelo saldo público. Margem de
  0,35s. Não recebe bônus um ataque iniciado tarde para punir a meditação.
- Uma nova exposição pode antecipar a pensada habitual após uma reação
  sorteada de 0,4–1,2s, observada no cache de 0,5s. Uma janela confirmada tem preferência sobre tarefas comuns; sobrevivência e
  corrida viável pelo núcleo ainda têm prioridade. A oportunidade mantém a reserva quando há ataque à própria
  torre; sem ameaça imediata, pode usar essa mana para punir.
- +MANA mantém as travas normais. +OURO aguarda terminar em condições
  normais; uma ameaça, corrida viável ou punição permite decidir outra ação.
  `order_started` só cancela a mineração após ação aceita, inclusive skill,
  para impedir pagamento no frame em que o herói já deixou a tarefa. Uma
  escolha vazia/recusada não cancela o ganho. INTERROMPER reativo também
  respeita a meditação e cancela +OURO após conseguir começar.
- `own_towers` e `lane.towers` contam militares; `own_mines` e `lane.mines`
  contam renda. Mina não entra no objetivo da build, na cobertura ou nos
  reforços do Zarak. Alvos inimigos incluem as minas: destruir renda tem
  valor próprio, além do valor da pancada e de derrubar uma torre.
- Ataques usam o mesmo destino norte/sul de `TowerAssault.begin`, inclusive
  na cadeia legada. Não escolhe torre sem destino legal nem com escudo
  visível. O legado só antecipa ataque por exposição com janela confirmada.

Nenhuma regra econômica, custo de jogador, progressão de skill ou carta
foi rebalanceada. ULT continua pedindo lane; skill continua automática.
Não foi executada partida, teste de gameplay, benchmark de celular ou
playtest online em dois aparelhos. A eficácia prática depende das partidas
jogadas pelo usuário.

Backup: `../backups/ia-economia-exposicao-2026-10-02/`.

### Compilação da integração

Compilação estática de 12 scripts em cópia isolada: 0 erros de GDScript.
Registro: `work/ia-economia-exposicao-2026-10-02/compilacao.log`.
O processo registrou limitações de escrita em user:// e certificados do sandbox,
além do aviso de UID de auction_payout já existente; nenhuma dessas mensagens
foi erro de GDScript. Sem partida, testes de gameplay ou playtest online.
