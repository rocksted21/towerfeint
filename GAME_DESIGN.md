# ARCANE FEINT — VISÃO DO JOGO

## 0. Quem assina

O jogo é publicado pela **BAIT GAMES**. Nome, símbolo (A MORDIDA), paleta e
regras de uso estão em `docs/GAMEDESIGN_marca.md`; os PNGs em `marca/`.

## 1. O que é Arcane Feint?

Arcane Feint é um Tower Defense PvP 1v1 em grid, visto de cima. Ele mistura defesa de rotas, blefe e leitura do adversário.

**Plataforma: CELULAR.** Toda tela é desenhada pra tela pequena e dedo — texto
grande e resumido, alvo de toque largo, nada de legenda miúda. Se uma
informação só cabe em letra pequena, ela é cortada, não encolhida. Os pisos de
fonte e de alvo de toque estão na REGRA ZERO do CLAUDE.md.

O mapa é dividido entre Azul e Vermelho, com torres neutras disputadas no centro. Cada jogador possui um herói: a sua peça estratégica no tabuleiro. Ele se move por células para construir, capturar, blefar ou interromper rituais.

O jogo **não pausa**. As tropas marcham e lutam continuamente; torres atiram continuamente e os núcleos podem sofrer dano a qualquer momento. A geração de reforços acontece na virada de cada batida, enquanto as **ordens dos heróis** também usam batidas simultâneas.

## 2. A regra central: batidas simultâneas

> **ATUALIZAÇÃO 2026-09-16 — a virada não tem mais relógio de combate.**
> O texto abaixo descreve a forma antiga (batida de tempo fixo). Hoje a virada
> tem duas fases:
>
> 1. **DECISÃO** — mundo parado. Cada jogador tem **14 segundos normais + um
>    banco de até 10 segundos** (o que sobra dos 14 volta pro banco; o que passa
>    é cobrado dele; prazo pessoal vencido entrega a jogada sozinho). Ver
>    `docs/notas/match__decision_bank.md`.
> 2. **COMBATE — sem tempo.** A fase só termina quando a **última tropa do
>    campo morreu ou pontuou**. Não nasce leva nova no meio: quem venceu o
>    choque no centro segue marchando e ainda precisa atravessar as torres do
>    rival — pontua ou morre. O herói fica castando o ritual a fase inteira,
>    então é ali que o INTERROMPER acontece. Há um piso curto (pra dar tempo de
>    ler e interromper) e um teto de segurança contra campo travado. Ver
>    `docs/notas/match__combat_phase.md`.
>
> A partida **acaba na virada 20** (não por relógio): quem tiver mais vida no
> núcleo vence. A faixa de virada abre na virada 10, junto do degrau da renda.
> O cronômetro na tela só mede quanto tempo a partida levou.

Uma batida dura 5 segundos.

Durante toda a batida, cada jogador escolhe em segredo uma ação e traça a rota do seu herói. O rival não vê a rota nem a intenção durante esse planejamento; não existe vantagem em esperar até o último segundo.

Quando a batida vira:

1. As duas ordens são reveladas ao mesmo tempo.
2. Os heróis começam a executar suas rotas, célula por célula.
3. Ao alcançar o destino, a ação fica preparada; construção, captura e Feint só começam na batida seguinte.
4. Enquanto a ordem anterior está sendo executada, já começa o planejamento secreto da próxima batida.

Assim, no começo da partida o jogador planeja a primeira ordem. Na batida seguinte ela aparece e o herói a executa; nesse mesmo momento o jogador já prepara a próxima. Sempre há ação visível e uma decisão secreta sendo preparada.

### Tesouraria da batida

Cada jogador começa com **45 ouro**. No começo de cada batida, a tesouraria deposita **+5 ouro** uma única vez; não há ganho durante a contagem regressiva. Logo, o ouro gasto em uma torre, wave ou interrupção fica indisponível até a próxima virada. Isso torna blefes e respostas defensivas escolhas com custo real, em vez de recursos que se recompõem no meio da decisão.

## 3. Herói, rota e rituais

O jogador não movimenta o herói livremente em tempo real. Ele define uma **ordem**, com uma rota desenhada no grid, para a próxima batida.

Quando a execução começa, a rota e a intenção ficam visíveis para ambos. É aí que surge o mind game: o inimigo vê para onde você foi, mas precisa decidir se aquela intenção é real ou um blefe.

Ao chegar ao alvo, o herói espera a próxima batida para iniciar o ritual (casting). O ritual é visível, possui uma barra de **três estágios** e não deixa o herói travado: depois que o ritual começa, o jogador pode preparar outra ordem.

Porém, o ritual só progride enquanto o herói permanece presente no alvo. Se ele sair, o ritual pausa e pode perder progresso. Portanto, abandonar uma construção ou captura para responder ao rival tem um custo real.

O herói pode voltar ao alvo pausado por uma ordem gratuita de **Voltar ao ritual**. Cada herói pode manter **um ritual atual e um único ritual pausado**. Ao iniciar outro, o ritual atual ocupa a vaga de pausa; se ela já estiver ocupada, o mais antigo é abandonado definitivamente. Isso permite responder e reposicionar sem transformar o mapa numa coleção de rituais falsos simultâneos.

## 4. Ações iniciais

### Construir torre

O herói vai até uma célula válida; na batida seguinte, inicia a construção. A torre só nasce ao completar os três estágios do ritual; não é criada instantaneamente. Construir custa 40 ouro.

### Feint

Feint custa 10 ouro e sempre imita a ação mais natural daquele alvo, mas não produz efeito ao terminar:

- Em uma célula livre azul, imita **Construir torre**.
- Em uma torre neutra — inclusive uma torre neutra já capturada pelo rival — imita **Capturar**.
- Em uma torre inimiga construída, imita **Profanar**.
- Sobre um ritual inimigo visível, imita **Interromper**.

Isso permite ao jogador blefar a resposta específica que o rival espera, sem criar prédio, tomar torre, desligar disparos ou cancelar ritual de verdade.

### Capturar torre

O herói vai a uma **torre neutra** e, na batida seguinte, inicia o ritual de captura. A captura custa 30 ouro e exige permanência até o fim dos três estágios; sair interrompe o progresso.

Ao completar o ritual, a torre entra para o time que a conquistou e passa a atirar por ele. Ela recebe também um pequeno **estandarte dourado** com a cor do dono: assim fica claro que não é uma torre construída, e sim uma torre neutra conquistada. Essa torre continua contestável: o rival pode capturá-la de volta. Torres construídas, por outro lado, nunca podem ser tomadas por Capturar.

### Profanar torre

O herói canaliza uma profanação em uma torre inimiga **construída**. Ao fim dos três estágios, o selo arcano apaga seus disparos por **três batidas**; a torre permanece do dono original e volta a funcionar depois. Profanar custa 30 ouro *(corrigido 2026-08-28 — este texto dizia 50, desatualizado; o valor em código sempre foi `PROFANAR_COST := 30`, ver [arcane_feint_match.gd](scripts/arcane_feint_match.gd))* e substitui o termo técnico moderno “hack” por uma ação coerente com Vharanor e a magia proibida. Torres que nasceram neutras e foram capturadas não podem ser profanadas: elas continuam sendo objetivos de captura.

### Interromper ritual

> **2026-09-06 — INTERROMPER NÃO CUSTA MAIS OURO.** Ele custa **carga**: cada
> herói entra com 2, gasta 1 por cancelamento e recupera 1 a cada 3 viradas.
> A razão é o core do jogo: torre é *juros* (20 de ouro que cospe tropa toda
> virada até o fim da partida) e cancelar é *consumo* (nada em pé depois).
> Enquanto os dois saíam da mesma carteira, guardar ouro pra cancelar era
> matematicamente pior — e, como ninguém cancelava, **o Feint não valia nada**.
> E o loop que fecha o desenho: **blefe mordido devolve carga pra quem blefou**.
> Blefar bem deixou de ser só uma perda pro outro e virou munição pra cancelar a
> jogada de verdade dele. Os números moram em
> `tuning/interrupt_charge_tuning.tres`; o texto abaixo descreve o custo antigo
> em ouro, que só volta a valer com `InterruptChargeTuning.enabled = false`.

Ao ver qualquer ritual inimigo visível — construção, captura ou profanação — o jogador pode mandar o herói interromper. Diferente de toda outra ordem (que só sai do lugar na virada seguinte), Interromper é a única ação que sai andando **na hora do clique**, sem esperar o turno virar — é a resposta reflexo do jogo. Custa 30 ouro, só funciona quando o herói está fisicamente ao lado do alvo e resolve **assim que ele chega**, em tempo real, dentro da própria batida — não precisa esperar a barra do ritual inimigo completar. Se o herói chegar antes do inimigo sequer ter começado a canalizar ali (o inimigo também precisa andar até o próprio ritual), ele fica montando guarda e tenta de novo a cada batida até o ritual aparecer, ou desiste se faltar ouro na hora.

*(corrigido 2026-08-28 — este parágrafo estava desatualizado)* Interromper **cancela o ritual inteiro na hora** em que o herói chega: o progresso não vira "-20%", ele some por completo (`ritual_system._try_resolve_interrupt`, `_set_project(enemy, {})`). O recuo parcial de 20 pontos percentuais existiu numa versão anterior e foi removido em 2026-08-21 — com `PROJECT_TICKS` baixo (2), um recuo de 20% parecia não fazer nada na prática ("a tela dizia 'interrompeu' e o ritual terminava assim mesmo"). A barra não some sem rastro: ela vira cacos e o rótulo risca, virando "CANCELADO" — é isso que hoje comunica que algo real aconteceu, não um número de progresso.

### Menu contextual das torres

Clicar numa torre abre somente as ordens válidas para aquele alvo, para que a decisão caiba na janela de cinco segundos. Torres neutras capturadas mostram ações de **Capturar** e Feint de captura, nunca Profanar. Se houver ritual inimigo, o menu mostra **Interromper** (real) e **Feint de Cancelar** (blefe). Se houver ritual próprio pausado, o menu mostra exclusivamente **Voltar ao ritual**; nenhuma outra ação pode substituir a continuação naquele alvo.

### Disputa por torre neutra

Se os dois lados estiverem tentando capturar a mesma torre neutra, os rituais congelam e a próxima batida abre um leilão secreto. Cada lado escolhe um lance em ouro; os valores são revelados na virada seguinte.

- O maior lance mantém a própria ação em andamento; a ação rival é cancelada.
- O lance do vencedor é entregue ao perdedor. O lance do perdedor é perdido.
- Se o vencedor estava fazendo um Feint de captura, o Feint continua normalmente — a torre ainda não muda de dono.
- Em empate, os dois lances são perdidos, as duas ações são canceladas e a torre continua neutra.

### Grid de construção e rotas

O grid possui sete linhas. As linhas **0–1** no topo e **4–5** na parte inferior são exclusivas para torres e rituais de construção. As linhas **2–3** no meio são as duas rotas das tropas; nenhuma torre pode ser construída nelas e toda unidade nasce e marcha apenas por elas. A linha **6** fica desativada durante esta fase de testes.

As torres iniciais Azul, Neutra e Vermelha ficam na faixa superior de construção. Uma torre superior reforça a rota superior; uma torre inferior reforça a rota inferior.

### Reforços, evolução e zonas de combate

No início de cada batida, cada núcleo cria **uma única unidade**, sempre — não importa se é a batida 1 ou a batida 40. O tipo alterna entre Esqueleto e Espadachim a cada reforço. P1 e P2 alternam esse reforço entre as duas rotas; o reforço nasce no primeiro grid de P1 e no último grid de P2. As unidades nascem separadas e só formam grupo após entrar numa zona de combate.

O núcleo **não escala com o número da batida**. Partidas são desenhadas para serem curtas, e um núcleo que gera mais tropas quanto mais a partida avança vira uma enxurrada de trashmob sem controle do jogador — além de apagar o motivo de construir torre, já que ela também soma só +1 fixo. Todo crescimento real de exército deve vir de decisão paga do jogador: construir torres (que dobram/triplicam o fluxo daquela rota) ou comprar uma wave.

Além do núcleo, cada torre ativa cria exatamente **uma unidade** por batida, sem custo e sem clique — e como o núcleo é fixo, essa unidade extra é sempre proporcionalmente relevante, não ruído. Torres neutras não criam tropas; torres profanadas também ficam sem reforço enquanto o selo estiver ativo. As tropas marcham em tempo real rumo ao núcleo rival. Ao encontrar tropas inimigas, nasce uma **zona de combate**: as tropas param, lutam e só voltam a avançar quando não houver bloqueio inimigo.

Cada tropa tem HP alto de propósito: com poucas unidades em campo, uma tropa singular precisa ter peso — aguentar vários tiros de torre, não morrer num só golpe. Isso troca "trashmob descartável" por confrontos que realmente contam.

As duas rotas são caminhos separados durante a marcha, mas uma única **faixa de combate**. Uma luta iniciada na rota superior pode receber aliados da inferior quando eles chegam próximos na horizontal: eles ocupam flanco e retaguarda, sem teleportar. Duas lutas próximas, uma em cada rota, passam a ser a mesma zona. A zona serve para coordenar a formação; ela não interrompe a marcha por si só. Cada tropa só para quando alcança seu próprio alcance de ataque, evitando que os dois exércitos congelem antes do contato. Tropas distantes continuam na própria rota e podem pressionar o núcleo enquanto a batalha acontece.

Uma torre pode evoluir por ritual de três estágios. Evoluir aumenta a qualidade do reforço, não sua quantidade, para evitar crescimento explosivo:

- **Nível 1:** Esqueleto (7 HP), 1 unidade por batida.
- **Nível 2:** Beholder (9 HP, 1 dano e ataque à distância de 2 grids), 1 unidade por batida. Custo: 30 ouro.
- **Nível 3:** Beholder Arcano (13 HP, 2 dano e ataque à distância de 2 grids), 1 unidade por batida. Custo: 55 ouro.

O jogo não exibe uma multidão de sprites no celular. Unidades do mesmo time, tipo e rota formam um **grupo persistente** quando entram numa zona de combate. Na tela, o grupo é um único representante com contador — por exemplo, `×3`, `×8` ou `×12`. O contador não é vida abstrata: internamente, cada integrante conserva seu próprio HP. O contador só diminui quando uma unidade morre; dano restante passa para o membro seguinte.

O contador usa somente texto (`×N`), sem caixa de fundo, com contorno escuro para continuar legível em qualquer terreno. Ele fica na retaguarda visual da formação: à esquerda para o Azul e à direita para o Vermelho. Barras de vida ficam desativadas para tropas normais; elas serão reservadas para elites e chefes.

Após vencer, um grupo não se desfaz. Ele continua marchando como formação e pode absorver novos reforços do mesmo tipo que chegam perto. Assim, um grupo `×6` que recebe três aliados passa a `×9`; se perder duas unidades, passa a `×7`.

Tipos diferentes **não se fundem**. Dois tipos melee podem compartilhar a mesma posição lógica de frente: são desenhados um pouco acima/abaixo dentro da mesma célula e ambos atacam normalmente. Beholders são unidades ranged: marcham até detectar um inimigo a 2 grids, param nessa distância e lançam projéteis, permanecendo aproximadamente um grid atrás da infantaria. Isso prepara a composição futura de até quatro tipos de tropas por herói: frente de melee, apoio, alcance e magia podem lutar juntos, mas continuam com identidade, contador e HP próprios.

Os tipos iniciais são:

- **Esqueleto:** unidade básica de melee, com 7 HP.
- **Espadachim:** segunda unidade básica de melee, com os mesmos atributos iniciais do Esqueleto: 7 HP e 1 dano.
- **Beholder:** unidade arcana ranged, com 9 HP e 1 dano. Detecta e ataca inimigos a 2 grids com um projétil.
- **Beholder Arcano:** evolução de elite, com 13 HP e 2 dano; conserva o alcance de 2 grids e o ataque por projétil.

O efeito visual disparado pelo Beholder é configurável no Inspector da cena `Beholder.tscn`, pelo campo **Ataque à Distância → Projectile Scene**. A partida usa a cena escolhida em `scenes/Projectiles` a cada ataque.

Além dos reforços das torres, uma wave comprada continua sendo uma pressão extra de três unidades, escolhida pelo jogador e paga com ouro. Ao alcançar o núcleo inimigo, cada membro sobrevivente de um grupo causa dano; uma formação grande é, portanto, uma ameaça proporcional ao seu contador.

## 5. O núcleo do blefe

Construção real e feint precisam parecer iguais quando reveladas. A diferença só aparece na resolução.

O rival vê o seu herói indo para uma célula e, somente na batida seguinte, iniciando um ritual. Ele tem uma escolha difícil: ignorar e aceitar o risco de uma torre/captura real, ou gastar ouro e uma ordem para tentar interromper. Um Feint não cria ouro diretamente: ele custa menos que uma construção real e pode induzir o rival a gastar ouro, tempo e uma ordem numa interrupção inútil. O preço do blefe é o tempo do seu próprio herói, que deixou de avançar uma torre ou captura real naquele momento. Se você blefa demais, ele aprende a ignorar. Quando ele passa a ignorar, a construção real se torna perigosa de novo.

O jogo não é sobre reagir mais rápido; é sobre prever a intenção do outro com informação incompleta.

## 6. Defesa em tempo real

Torres defendem rotas e disparam automaticamente contra tropas inimigas dentro do alcance. Sua força cresce por nível:

- **Nível 1:** 2 de dano a cada 1,5 s.
- **Nível 2:** 3 de dano a cada 1 s.
- **Nível 3:** rajada de dois tiros de 3 de dano, separados por 0,1 s; 1 s de cooldown após a rajada.

Para manter a partida estável com muitas torres, os tiros entram numa fila global: o jogo resolve no máximo um tiro de torre a cada 0,1 s. Cada torre conserva seu cooldown próprio e só pode manter uma rajada pendente, evitando acúmulo de processamento.

### Identidade dos 4 arquétipos

Os quatro slots (`melee_base`/`melee_especial`/`alcance`/`especial`) não mudam só a tropa que nascem — cada um também ataca (ou apoia) de um jeito diferente. Idêntico pros dois heróis: a assimetria de Orc vs Vampiro vive na tropa, não na defesa.

- **`melee_base` — Bastião (pivô 2026-08-20: suporte, não dano; balanceamento 2026-08-21: 1 alvo/cooldown fixo):** alcance curto, mas "veste" **1** tropa aliada por disparo — a mais próxima —, com cooldown fixo de 1s em todo nível; nível 1 recarrega um escudo consumível (absorve 1 golpe inteiro); nível 2/3 soma redução de dano permanente. Não ataca mais o inimigo.
- **`melee_especial` — Brutamontes:** equipa aliados com uma espada persistente. Ela aumenta o dano do ataque normal em 60/80/100% nos níveis 1/2/3; a aparência da espada muda junto com o nível. A animação e o efeito de impacto acontecem no mesmo instante em que o golpe normal causa dano. Cada ativação equipa 1/2/3 aliados novos; ao subir a torre, as espadas já entregues também melhoram, mesmo fora do alcance. Não há críticos, ataques extras nem alcance adicional.
- **`alcance` — Sentinela:** o maior alcance dos quatro, e sempre mira o grupo com **mais HP restante** dentro do alcance (a ameaça real), não o primeiro que aparece.
- **`especial` — Arcano:** dispara raro (cooldown bem mais longo), mas quando dispara acerta **todos os grupos inimigos no alcance de uma vez**, dano cheio, instantâneo — artilharia, não sustain. É a resposta certa contra uma wave grande vindo de uma vez.

Waves continuam andando e lutando entre uma batida e outra. O jogador deve administrar ouro entre defesa imediata, novas waves e as ordens estratégicas do herói.

Uma torre neutra no centro é um ponto de disputa: capturá-la amplia a defesa e cria novos caminhos de pressão, mas deixa o herói exposto e ocupado em um ritual visível.

## 7. Vitória

Cada lado possui um núcleo. Waves que atravessam a defesa atacam o núcleo inimigo. Vence quem destruir o núcleo rival.

## 8. Lore: Tides of Eternity

O Império de Vharanor domina as terras com punho de ferro, erguendo fortalezas e substituindo cavaleiros por autômatos sombrios e torres energizadas por magia arcana.

Nos calabouços subterrâneos, prisioneiros, rebeldes e sobreviventes despertaram magia proibida. A rebelião começa nas profundezas: cada torre conquistada e cada feitiço lançado aproxima o confronto final contra o Império.

### Os Arquitetos

Antes de Vharanor existir, algo já erguia torres e dava vida a servos de pedra e osso. Ninguém no Império lembra o nome de quem fez isso — só que um dia as torres já estavam lá, zumbindo com uma energia que a magia arcana de Vharanor apenas imita, sem entender. O Império chama esse povo sumido de **Arquitetos**: nem deuses, nem homens, desaparecidos há tanto tempo que só restam as marcas do que fizeram.

As **torres neutras** são relíquias originais dos Arquitetos — por isso não pertencem a Vharanor nem aos rebeldes: pertencem a quem já não existe. Capturar uma não é conquistar, é ocupar um vazio.

Os **eventos aleatórios do mapa** (baú caindo do céu, gerador brotando da terra) são ecos — fragmentos do trabalho dos Arquitetos que ainda vazam pro mundo de tempos em tempos, como se o que os fez ainda estivesse, em algum lugar, terminando o serviço.

O **gerador de cargas** é o achado mais perigoso dessa lore: uma réplica pequena e imperfeita do que os Arquitetos usavam para dar vida às primeiras tropas. Quando um herói planta uma carga nele, não está fabricando um soldado — está repetindo, sem saber, o mesmo gesto que fez os primeiros autômatos existirem. Ninguém que usa o gerador entende como ele funciona. Só funciona.

A pergunta "quem nos criou" não precisa de um NPC parado explicando nada — ela mora nas próprias tropas em campo. Um Esqueleto marchando pra morrer numa disputa de torre não sabe por que existe. Um Beholder que atira sem ordem não sabe quem o fez atirar. Isso pode virar falas de ambiente (barks curtas, geradas em lote — ver ideia de Provocações abaixo), por exemplo:

- "Por que marcho?"
- "Alguém me fez. Não sei quem fez esse alguém."
- "Se sirvo a Vharanor, quem serve os Arquitetos?"
- "O gerador me deu forma. O que deu forma ao gerador?"

A pergunta ecoa em quem o jogador *usa*, não em quem ele *é* — cada torre e cada tropa vira uma pequena repetição da mesma dúvida sem resposta. Isso também rima com o Império já ter automatizado cavaleiros (seção 1): Vharanor também não entende totalmente o que fez, só copiou os Arquitetos.

**Cuidado de frequência:** falas filosóficas repetidas toda hora, em cima de tropas que já nascem uma por batida nas duas rotas, enjoam rápido. Pra não virar ruído de fundo constante, restringir a um cooldown longo por partida (não por tropa, não por batida) e sortear de um pool grande pra nunca repetir a mesma fala em sequência. Essas falas filosóficas ficam reservadas só pros autômatos de Vharanor (Esqueleto, Espadachim, Beholder, todos "copiados" dos Arquitetos) — o lado rebelde não duvida da própria existência, escolheu a magia proibida por conta própria.

**Duas camadas de bark, não uma só.** As falas existenciais acima são a camada rara e filosófica — cooldown longo, só um dos lados. O dia a dia do "ruído social" (seção 9.4) é outra camada, mais frequente e leve: **cada herói fala de acordo com a própria identidade**, não com a lore dos Arquitetos:

- **Orc (Azul):** grosseiro, direto, valentão — o herói é forte e simples, sem filosofia. Gramática quebrada de propósito, humor de brutamontes. Ex.: "Torre boa. Eu quebra torre.", "Isso dói? Bom.", "Corre não, eu já cansei." (Evitar termos registrados de franquias existentes tipo "WAAAGH" — o tom é o mesmo trope de orc bruto e burro, a palavra é original.)
- **Vampiro (Vermelho):** frio, aristocrático, referências a sangue/noite/eternidade. Ex.: "Mais uma noite, mais um sangue.", "Eternidade é só esperar minha vez.", "Seu medo tem um cheiro doce."

Essas falas de personalidade são as que tocam no cooldown curto da seção 9.4 (reagindo a evento de partida); as existenciais dos Arquitetos ficam reservadas pra ocasiões mais raras e específicas (ex.: primeira vez que alguém usa o gerador de cargas, ou quando um Esqueleto/Beholder morre).

## 9. Ideias futuras (não implementadas)

Brainstorm registrado em 2026-08-20 para pedir implementação depois. Nada aqui está no código ainda.

### 9.1 Eventos aleatórios de mapa

> **IMPLEMENTADO em 2026-08-26 como a RELÍQUIA** — ver `scripts/events/map_event_system.gd`. O resto desta seção continua sendo brainstorm não implementado (células de risco marcadas, névoa, meteoro, rachadura, torre instável, onda dupla). O que foi construído está descrito em **9.1.1** logo abaixo; as decisões lá substituem o que estiver em conflito no texto original desta seção.

Sabor roguelike: o sorteio (quais células, qual evento, quando o timer dispara) é refeito a cada partida, pra nenhuma partida jogar exatamente igual à anterior. Nenhum evento aqui é decorável — é leitura de risco em tempo real, não memorização de mapa.

#### 9.1.1 A Relíquia (implementado)

**Onde.** Célula fixa: coluna do meio (5), primeira fileira da zona de construção do **sul**. É o espelho exato da torre neutra, que fica na primeira fileira da zona do **norte**. O mapa passa a ter dois objetivos centrais, um em cada metade, com **mind games opostos**: a torre neutra é lenta (ritual de três estágios, dá pra blefar, dá pra interromper), a relíquia é seca (sem cast, sem blefe, sem cancelar). A coluna do meio é terra de ninguém — o azul só constrói até a coluna 4 — e os dois heróis nascem à mesma distância dela.

**Sem ação nenhuma.** A relíquia não abre menu de contexto, não vira projeto e não entra em `towers`. Não tem Feint (Feint só existe pra imitar uma ação real) e não tem Interromper (Interromper só existe pra empurrar uma barra de ritual pra trás, e aqui não há barra). O jogador só **anda até lá** e, se houver disputa, **escolhe um número**.

**Quanto tempo o aviso dura: `PROJECT_TICKS` batidas** (hoje 2), amarrado à constante, não a um número próprio — se a duração do ritual for retunada, o evento reajusta junto. O motivo: com `HERO_STEP_TIME = 0.34` e `BEAT_LENGTH = 7`, o herói cruza o mapa inteiro (17 células ≈ 5,8s) dentro de **uma** batida. Distância nunca é obstáculo. O que faz "ir na relíquia" ser uma decisão é o custo de oportunidade — se o aviso dura o mesmo que um ritual, ir lá custa exatamente um ritual. Aviso de 1 batida seria de graça (os dois iriam sempre); de 3+ traria de volta o "travado" da seção 9.6.

**O prêmio é aberto; o que esconde é o *quando*.** O leilão já tem uma camada secreta — o lance do rival — e essa é a boa, porque é sobre o adversário. Esconder também o valor do prêmio empilharia uma segunda incógnita e mataria a leitura: com o prêmio aberto dá pra pensar "vale 40, ele vem com tudo"; escondido só dá pra chutar. Então **em que batida** a relíquia aparece é sorteado e secreto (janela: batidas 5 a 12), mas assim que o marcador acende ele já vem com nome (e o ganho, quando houver) escritos. Regra geral que sai daí: **tem lance envolvido → informação aberta; não tem lance → pode esconder** (é por isso que o 50/50 escondido das 4 células marcadas continua válido: aquelas não têm leilão).

**Congelamento na aparição.** Quando a relíquia acende, o mundo inteiro para por 1,1s, no início da virada, antes de qualquer ordem ser revelada. Reusa o mesmo mecanismo do cancelamento (`ritual_system._begin_dramatic_freeze`, `Engine.time_scale` descendo em rampa, contado em tempo real), com duração própria e sem as deixas de som do cancelamento.

**Todo prêmio é de graça (2026-08-26).** Antes cada prêmio tinha um preço-desconto que era o piso do leilão. O usuário notou que isso encolhia o leilão demais: com a Torre Nível 1 saindo por 15, ninguém sentia sentido em apostar 40 quando por 30 (o custo real da torre) já dava pra comprar uma pronta na loja — o preço da relíquia virava teto psicológico do lance. Zerando o custo, o piso cai pra 0 (igual ao leilão da torre neutra) e o lance fica livre pra subir sem parecer desperdício. O freio contra "ir lá sempre é lucro puro" continua existindo — é o custo de oportunidade das batidas de herói gastas indo até a relíquia em vez de tocando o ritual do outro lado do mapa — só que agora é o único freio, não dois empilhados.

| Prêmio | Vale (referência) | Estado | Observação |
|---|---|---|---|
| Wave grátis (6 tropas) | 50 | **ativo** | Pressão imediata, não economia; sai pela rota de baixo, com um pequeno atraso entre as duas sub-waves pra não nascerem empilhadas (bug corrigido em 2026-08-26). Renomeada de "Wave dupla" em 2026-08-30 — lê melhor contra o ENVIAR WAVE de 50 |
| Baú de ouro (+30) | 30 | **ativo** | Reativado em 2026-08-30, subiu de +18 pra +30. Os dois prêmios comuns ALTERNAM (wave, baú, wave, baú...), não sorteiam — ver `_next_common_prize` |
| Torre nível 1 | 30 | desligado | Nascia na própria célula, alimentando a lane de baixo |
| Torre nível 2 | 70 | desligado | Era a manchete — o prêmio que fazia valer largar um ritual pela metade |

**Por que as duas torres saíram (2026-08-30).** O prêmio de torre nascia **na
própria célula da relíquia**, que é a única célula de evento do mapa. A partir
do primeiro prêmio de torre entregue, aquela célula ficava ocupada pra sempre e
**todo evento seguinte morria** no guard "sem espaço" de `_spawn_event` /
`_spawn_attribute_event`, que adiava +1 virada indefinidamente — era isso o
"quando uma torre é conquistada nos eventos de relíquia, os eventos param de
acontecer". No lugar delas voltou a **Wave dupla**, que estava só desligada da
lista desde 2026-08-29 (a entrega dela em `_grant` nunca quebrou). `_grant_tower`
continua no arquivo: pra a torre voltar, ela precisa antes nascer **fora** da
célula do evento.

**Como o marcador é escrito na tela.** O quadrado embaixo da caixa era desenhado à mão (`draw_rect`); virou um `Sprite2D` de verdade (`scenes/EventMarker.tscn`, instanciado por `map_event_system._show_marker`) — troca de arte é só arrastar a textura no nó `Icon` da cena, sem mexer em código. A caixa acima continua uma única caixa, com o nome do prêmio, o **ícone da moeda** do jogo e o número — o valor nunca vira palavra ("OURO", "PAGA", "SEM CUSTO" saíram). O que você *recebe* aparece com "+" (`+18`); como todo prêmio agora é de graça, nenhum mostra número sem sinal, e o que não dá ouro (torre, wave) não desenha moeda nenhuma. A contagem em turnos NÃO aparece mais escrita embaixo da célula (removida em 2026-08-26): como toda relíquia dura exatamente `PROJECT_TICKS` (2), o número virou informação repetida — quem já sabe a regra não precisa reler "2 TURNOS" toda vez. A urgência continua legível pelo pulso do marcador, que acelera perto do fim.

**O leilão da relíquia usa a MESMA regra do leilão de torre (unificado 2026-08-30)** — antes disso pagava o BANCO em vez do perdedor, justamente pra evitar que aparecer, dar lance de 1 e perder de propósito rendesse quase todo o lance do vencedor de lucro puro. O usuário pediu que existisse **um leilão só** pra tudo no jogo; a diferença de valor entre um baú de ouro e uma torre virou responsabilidade do BALANCEAMENTO DOS PRÊMIOS (o que cada um vale), não da regra do leilão em si. Regra única, em todo leilão do jogo: o vencedor paga o próprio lance, e esse lance inteiro vai pro perdedor (empate queima os dois lances). Perder sai sempre no lucro — é sempre racional entrar em qualquer disputa, mesmo blefando.

**Empate:** ninguém leva, ninguém paga, a relíquia se desfaz. Faz número redondo virar armadilha e empurra os lances pra 21, 23, 19.

**Correção 2026-08-26:** o clique na relíquia não fazia nada. Causa: toda ordem do jogo (torre, captura, feint, etc.) exige uma AÇÃO selecionada primeiro; sem ação selecionada, o clique só abre o menu de torre se a célula for "buildable" (`cell.x <= 4`) ou já tiver algo nela — e a relíquia mora na coluna 5, fora dessa faixa. O jogo já tinha um tipo de ordem `"move"` pronto (`_plan_at`'s fallback, e `_begin_order`'s `"move"` case) mas nenhum caminho de clique conseguia alcançá-lo. Corrigido em `_unhandled_input` ([arcane_feint_match.gd](scripts/arcane_feint_match.gd)): clicar na célula da relíquia sem ação selecionada agora chama `_plan_at` direto, que monta a ordem de movimento puro.

**Repete a partida inteira (2026-08-26).** Era uma relíquia por partida (deixado assim pro primeiro teste ser legível); o usuário achou devagar demais. Agora toda vez que uma se resolve — alguém levou, ninguém foi, ou empate no leilão — a próxima já é sorteada pra `REPEAT_BEAT_MIN`–`REPEAT_BEAT_MAX` (4-7) batidas depois (ver `_schedule_next_relic`), uma janela mais curta que a de abertura (5-12): a primeira dá tempo da economia engrenar antes do primeiro susto, as seguintes podem vir mais em cima uma da outra.

**Desistir do próprio ritual (2026-08-26).** Antes o único jeito de largar uma torre em construção pra correr até a relíquia (ou qualquer outro lugar) era andar embora e deixar o progresso decair sozinho — 1 ponto por batida, mas o projeto nunca zerava de verdade, então nunca dava pra saber se realmente tinha "desistido". Agora o menu da torre (clicando na célula do próprio ritual) sempre mostra **DESISTIR DO RITUAL**: cancela na hora, sem devolver o ouro já gasto — a mesma penalidade que um INTERROMPER inimigo já aplicava, só que autoinfligida. Reusa o efeito visual do cancelamento (a barra vira cacos, o rótulo risca e vira "CANCELADO"), sem o popup de moedas nem o golpe de pose do herói, porque ninguém "ganhou" com isso.

**Célula de risco marcada na batida 0.** Antes da partida começar de verdade, 4 células do mapa são sorteadas e marcadas como "instáveis" — 2 na faixa de tropas (linhas 2-3) e 2 na faixa de construção (linhas 0-1/4-5), simétricas entre os lados. Os dois jogadores veem as 4 marcas desde o início: é informação simétrica, não surpresa. O que fica escondido é **quando** cada célula marcada vai disparar e **se o evento vai ser bom ou ruim** (50/50) — só quando estiver perto de resolver é que aparece o telegraph de N batidas de antecedência (igual ao resto desta seção). Construir ou passar tropa numa célula marcada é uma aposta assumida: quem constrói uma torre ali sabia do risco desde a batida 0, então perder essa torre pra um evento ruim não é golpe sem aviso — foi decisão informada, coerente com o princípio da seção 5 (prever, não reagir).

Fora das 4 células marcadas, também pode surgir o evento padrão: em algum grid neutro do mapa, um marcador aparece anunciando que algo vai surgir em N batidas (ex: 2) — um baú caindo do céu, algo brotando da terra. É puramente um bônus: **não tem cast nem Feint próprios**. Quando o timer chega a zero:

- Se **só um herói** estiver posicionado ao lado, ele pega o bônus direto, de graça — sem leilão.
- Se **os dois heróis** estiverem posicionados ao lado ao mesmo tempo, dispara o **mesmo leilão secreto** já usado para disputa de torre neutra (seção 4, "Disputa por torre neutra") — reaproveita a mecânica existente em vez de criar uma nova.

Cuidado de balanceamento: o valor do bônus precisa ser modesto perto da economia atual (45 ouro inicial, +5/batida, torre custa 40). Um drop de ~15-20 ouro já é sensível sem desequilibrar; 40+ ouro dá torre de graça pra quem vencer o leilão.

Variações do mesmo sistema de evento, todas reaproveitando estruturas já existentes (sem UI/ação nova):

- **Névoa temporária num grid**: por 2-3 batidas, quem não tem herói perto daquela célula não vê rota/intenção de quem passa por ali. Reforça o blefe (seção 5).
- **Cometa/meteoro anunciado**: aviso de dano em área numa célula específica, 2 batidas antes de cair — tropas que estiverem passando ali quando resolver tomam dano.
- **Rachadura temporária na rota** *(favorita do usuário, 2026-08-28 — priorizar na hora de implementar esta lista)*: bloqueia 1 célula da lane por N batidas, forçando as tropas a se aglomerarem na outra rota. Não precisa de grid novo (reusa lane existente) e tem leitura visual forte: dá pra ver o pelotão desviando em tempo real.
- **Torre neutra "instável"**: nasce desativada e ativa sozinha depois de X batidas — dá um relógio previsível para os heróis já estarem posicionados quando ela "acorda". *(2026-08-29 — a torre neutra virou a **Forja Abandonada**, que evolui sozinha a cada 6 batidas em vez de só "ligar". Ver seção 14.)*
- **Onda dupla surpresa do núcleo**: a cada N batidas (dentro de uma faixa aleatória), uma batida específica gera 2 unidades em vez de 1 nas duas rotas — evento simétrico (afeta os dois lados igual), só quebra o ritmo previsível.

### 9.2 Gerador de cargas

Um "core" secundário que nasce com **1 de 4 cargas possíveis** (ideia: ligar cada carga a um dos 4 tipos de torre por herói — melee_base/melee_especial/alcance/especial — assim o gerador rouba "identidade" do exército, não só quantidade). Cada carga instalada gera 1 tropa por batida (poderia ser a tropa base). O gerador em si nasce como um dos **eventos aleatórios** da seção 9.1, com duas camadas de ação distintas:

1. **Plantar a carga inicial — sem cast.** O gerador aparece, é disputado pelo leilão da seção 9.1 (ou pego de graça se só um herói chegou). Quem ganha a carga já pagou o preço da disputa ali; no início da batida seguinte, o herói simplesmente vai até o gerador e planta a carga, sem ritual — a decisão real já aconteceu no leilão.
2. **Roubar uma carga já instalada — ação de torre completa.** Essa sim usa toda a mecânica de Roubar/Feint de Roubar/Interromper, igual às ações sobre torre (seção 4): o ladrão cast-a um Roubar de três estágios; pode blefar com Feint de Roubar; o dono, se estiver perto, pode Interromper de verdade. É aqui que mora o mind game do gerador — a mesma tensão de blefe/leitura das outras ações, aplicada a cargas.

O gancho estratégico: **as cargas podem ser roubadas**. Um herói adjacente ao gerador rival pode roubar uma carga e recolocá-la no próprio gerador, agregando valor de spawn. Pontos em aberto para quando for desenhar de verdade:

- Definir a regra de roubo (precisa de ação tipo Interromper: presença ao lado, sem cast? O que acontece se o dono estiver defendendo ali?).
- Risco de bola de neve: quem rouba primeiro fica mais forte e rouba de novo. Considerar teto de cargas por gerador (ex: máx 3) ou cooldown/custo crescente para roubar.

### 9.2.1 Célula de atributo (buff móvel carregável, rascunho 2026-08-28)

Variação do evento padrão da seção 9.1 (marcador anuncia, N batidas depois resolve), mas o prêmio não é ouro/torre/wave — é um **buff temporário que o herói carrega pra própria zona**.

**Fluxo.** A célula brota num grid neutro, igual aos outros eventos. Quando um herói chega nela (sem cast — mesma regra "sem ação nenhuma" da relíquia, seção 9.1.1), ele a **leva pra própria zona** e ela se planta sozinha numa área lá (posição automática, sem escolha do jogador). A partir daí, **enquanto o dono estiver com o controle dela**, ela concede um buff passivo — o exemplo dado foi velocidade (heróis do dono se movem mais rápido), mas o mesmo sistema serve pra força, DEF etc.; cada célula nasce com **1 de N atributos possíveis** (mesmo padrão do "1 de 4 cargas" do gerador, seção 9.2).

**A disputa depois de plantada é o que puxa a mecânica de blefe já existente.** O rival pode ir até a célula plantada no território do dono e **iniciar um cast de captura** — reaproveitando a mesma janela de decisão de Feint/Interromper das seções 4 e 5: o dono vê o rival parado ali castando e precisa decidir, em tempo real, se acha que é ritual de verdade (interrompe) ou blefe (ignora e deixa castar, economizando a própria batida pra outra coisa). Zero mecânica nova nesse ponto — é literalmente reaplicar Feint/Capturar/Interromper (seção 4) a um alvo que não é torre.

**Pontos em aberto para quando for desenhar de verdade:**
- Captura da célula plantada dá o buff pro invasor, ou só remove do dono (efeito "sabotagem" em vez de "roubo")? Muda bastante o cálculo de risco de quem vai lá tentar.
- Duração do buff enquanto ninguém contesta: permanente até ser capturada, ou decai sozinha depois de X batidas (como o projeto de torre, 1 ponto/batida)? Permanente sem contestação favorece só ir lá uma vez e esquecer; decair mantém pressão pra repetir a jogada.
- Se ninguém pegar a célula a tempo (equivalente ao "ninguém foi" da relíquia), ela some sem efeito ou fica disponível até alguém buscar?
- Valor do buff precisa ficar modesto o bastante pra não virar "sempre vale mais que tocar ritual do outro lado" — mesmo freio de custo de oportunidade da seção 9.1.1, mas aqui, ao contrário da relíquia (prêmio aberto), o **atributo sorteado é a informação nova** — só se sabe qual buff é ao chegar perto ou ao vê-lo já ativo no rival, o que dá uma segunda camada de leitura (vale a pena mandar o herói só pra descobrir o que é, mesmo sem saber se vale a viagem?).

**Decisão 2026-08-28: preferência por "sem célula plantada".** Discutindo o problema de espaço físico no grid (ver 9.5 abaixo), o usuário preferiu não materializar um objeto novo no mapa — o buff vira **status grudado no próprio herói** (ele "carrega o amuleto") em vez de uma célula plantada numa zona. A disputa deixa de ser "invadir uma célula na base do dono" e passa a ser "ir bater no herói que carrega o buff" — ainda reaproveita a tensão de blefe/leitura (o rival se aproxima, o dono decide se reage), mas sem gastar espaço de grid novo.

**Decisão 2026-08-28: roubo usa presença física, sem perseguição — mas quem carrega a célula é quem arrisca ao se mexer, não o ladrão.** Primeira versão desta decisão (revisada no mesmo dia): tentou copiar a regra de Capturar 1:1 ("sair cancela o cast do atacante"), mas isso deixava o dono sempre fugir de graça e o roubo nunca completar — o usuário pegou o furo. Regra corrigida:
- P2 (ladrão) chega perto do herói do P1 (dono da célula) e inicia o cast de **Roubar**.
- **Se o P1 sair dali enquanto o cast estiver ativo, ele perde a célula na hora** — o buff transfere pro P2 imediatamente, sem esperar o cast completar. Fugir é a pior opção, não uma saída de graça.
- A defesa do P1 é **ficar e Interromper** o cast do P2 (mesma ação de sempre, §4 — cancela o roubo por completo, ver correção acima) — não fugir. Cria o dilema real: ficar custa o herói estar preso ali (não pode fazer outra coisa no meio tempo); fugir custa a célula inteira.
- Se for o **P2 (atacante)** que sai, o cast dele cancela normalmente — esse lado é igual a qualquer outro Interromper/ritual, porque o atacante só arrisca o próprio ouro gasto, nada além disso.
- Sem RNG — presença física e timing, igual ao resto do jogo (§5). Efeito colateral bom: se o P1 estiver no meio de outro ritual (ex. construindo torre) quando o roubo chega, cria um dilema de verdade — abandonar o próprio ritual pra defender a célula, ou perder a célula pra terminar o que já tava fazendo.

**IMPLEMENTADO em 2026-08-28** — ver `ritual_system.gd` (`_advance_projects`/`_complete_project`, tipo de ordem `"steal"`) e `arcane_feint_match.gd` (`_plan_at`, `_unhandled_input`). Reaproveita quase tudo do sistema de ritual já existente em vez de criar um sistema à parte:
- **Sem menu, clique direto** (mesmo espírito da Relíquia, §9.1.1): clicar no herói inimigo, sem nenhuma ação escolhida, já monta a ordem de Roubar — só aparece como clicável quando aquele herói carrega uma célula.
- **Custo: 30 ouro** — decisão do usuário 2026-08-28, igual a Capturar/Profanar (não igual a Interromper por coincidência; é que Profanar/Capturar/Roubar são as três ações que "tomam" algo do rival, custam o mesmo).
- **Feint de Roubar existe** — selecionar Feint e clicar no herói inimigo carregando uma célula agora imita um Roubar (barra de cast idêntica, sem efeito ao terminar), do mesmo jeito que Feint já imita Capturar/Profanar/Interromper pra outros alvos.
- **A "saída forçada" só conta se o roubo já tinha de fato pego o dono presente** (progresso > 0) — sem isso, um ladrão que chega numa célula onde o dono nunca esteve ficaria "roubando" alguém que nunca esteve ali. Chegando cedo demais, ele só monta guarda (igual ao Interromper esperando um ritual nascer) até o dono aparecer ou a ordem ser trocada.
- **Sem repertório de IA** — mesma decisão já tomada pra Interromper/Profanar (2026-08-28): a IA nunca inicia um Roubar contra o jogador. Só o jogador humano tem essa ferramenta.
- Não testado rodando o jogo (implementado só por leitura/escrita de código) — vale conferir na próxima sessão jogando.

**Redesenho 2026-08-28 (depois de testar jogando):** três ajustes na primeira sessão jogável.
1. **Até 3 células simultâneas, uma por atributo** — carregar força+defesa+velocidade ao mesmo tempo é permitido; pegar de novo o MESMO atributo só renova o valor, nunca soma nem empilha duas iguais. `game.hero_buff[team]` virou um dicionário por atributo em vez de um buff único.
2. **Velocidade afeta o EXÉRCITO, não o herói** — a primeira versão acelerava o passo do herói (mexia em `HERO_STEP_TIME`); o usuário testou e não sentiu diferença nas tropas, porque a intenção real era o exército, igual força/defesa. Corrigido: `value` de velocidade agora é o multiplicador direto de `TROOP_SPEED` (1.25 = tropas 25% mais rápidas), lido em `troop_combat._hero_velocity_scale`.
3. **Roubar leva o PACOTE INTEIRO, não uma célula por vez** — com até 3 simultâneas, "qual célula escolher" virou uma pergunta de verdade. Foram descartadas duas saídas antes de chegar nessa: sortear aleatoriamente (rejeitado — quebraria a regra "sem RNG em resultado de ação" que o resto do jogo segue à risca, §5) e um menu de escolha ao clicar no herói (chegou a ser implementado, removido no mesmo dia por ser complexidade desnecessária assim que "rouba tudo" virou a regra). O clique direto (sem menu) continua sendo a única interação.
4. **Agenda própria pra célula, em 3 janelas** — as 3 células aparecem uma vez cada, em ordem embaralhada. As duas primeiras ficam nas janelas 6–7 e 10–11; a terceira continua ancorada na fase da faixa de virada. Depois da 3ª, nenhuma célula nova nasce pelo resto da partida. Ver `MapEventSystem.ATTRIBUTE_WINDOWS`/`ATTRIBUTE_PRIZES`.
   - **Correção 2026-08-28 (bug visto jogando):** a 1ª versão sorteava o atributo de cada janela de forma independente das outras — dava pra sair força, defesa e força de novo, sem nunca soltar velocidade. Trocado por uma ORDEM embaralhada (`game.attribute_cell_order`, sorteada uma vez no início da partida com os 3 atributos) — cada janela consome o próximo item dela. Garante os 3 uma vez cada; só a ordem entre eles continua sorteada.
   - **Velocidade subiu de 1.25 pra 1.6** (2026-08-28, pedido do usuário: "não vejo mudança significativa") — 25% de marcha extra era sutil demais pra notar de relance no tabuleiro em meio às outras tropas.
5. **Aviso explicativo na primeira célula** — a primeira vez que uma célula aparece na partida, um modal (`AttributeCellIntroModal` em `MatchHUD.tscn`, mesmo padrão do `ContestIntroModal` do leilão) pausa o jogo e explica: buffa o exército inteiro, e o rival pode roubar tudo. Só aparece uma vez; da segunda célula em diante volta a ser só o congelamento dramático padrão.

**REMOVIDO 2026-08-30 — o ROUBAR não existe mais. A célula é de quem chegar primeiro.**

Tudo que está escrito acima sobre roubar a célula do herói rival é **histórico**: a mecânica foi implementada em 2026-08-28, jogada pela primeira vez em 2026-08-30 e retirada no mesmo dia. Decisão do usuário: *"vamos remover a mecânica de roubo, vai ficar complicado, já tem muita coisa no jogo."*

A célula de atributo continua exatamente como está no resto desta seção — nasce num grid neutro em 3 janelas, gruda no herói que chegar nela, buffa o exército inteiro. **O que mudou é que ela não sai mais das mãos de quem pegou.** A disputa acontece na corrida até ela e acaba ali.

*Por que caiu (vale registrar, pra não ser reinventada igual):* nenhuma das três versões fechou. A primeira travava o dono (sair de perto custava as células, então ele ficava parado assistindo a barra). A segunda tirou o cast e resolvia no toque — o que matava junto o Feint e o Interromper, e "o herói chega e rouba do nada" não é uma decisão, é um resultado. A terceira devolveu o cast e trocou a punição por duas saídas com preço (interromper OU sair de perto) — funcionava no papel, mas era uma quarta camada de leitura empilhada em cima de captura, profanação e interrupção, cada uma com seu próprio blefe. Peso de regra demais pro que a célula entrega. **Se um dia voltar, o problema a resolver não é a regra do roubo: é o orçamento de mecânicas da partida.**

*O que sobrou no código dessa passagem* (nada disso é do roubo, tudo é melhoria que ficou):
- `ritual_system._finish_order` deixou de ter uma lista de tipos escrita à mão e passou a ler a mesma `_is_ritual_order()` que `_execute_arrived_order` usa. Foi por essas duas listas divergirem que o roubo nunca chegou a funcionar de verdade — uma ordem que faltasse nas duas evaporava ao chegar, em silêncio.
- `tower_system._render_context_menu`: desenhar o painel do menu de contexto virou função separada de montar a lista de ações.

**A célula aparece três vezes por partida.** As três aparições usam a mesma ordem embaralhada dos atributos (força, defesa e velocidade), uma vez cada; depois da terceira, a agenda termina e não há novas células.

### 9.3 Relíquia móvel (variação do gerador)

Em vez de ficar fixa, nasce no centro do mapa e anda sozinha 1 célula por batida em direção aleatória. Segurá-la (herói ao lado) dá um bônus enquanto ela ficar ali, mas ela pode escapar para o lado do rival se ninguém a segurar — força movimento constante em vez de disputa pontual única.

### 9.4 Provocações durante o jogo

Canal de "ruído social" separado da mecânica de blefe, para reforçar o clima sem competir com o core:

- **Emote/frase pré-definida, não chat livre** — evita toxicidade em PvP 1v1 e combina com a lore (falas geradas em lote, ex. via CapCut premium, sem precisar gravar).
- **Cooldown curto** (ex: 1 provocação a cada X batidas) para não poluir a janela de decisão de 5s.
- **Prioridade: automático-contextual antes de manual.** Uma fala dispara sozinha reagindo a um evento da partida (cancelar ritual do rival, ganhar um leilão disputado) em vez do jogador precisar clicar num botão de emote no meio da decisão — mais barato de implementar e testa se o "clima" funciona antes de arriscar spam de texto manual.
- Serve de veículo pras duas camadas de bark da seção 8: no dia a dia, cada herói fala com a própria voz (Orc burro/valentão, Vampiro frio/aristocrático); só em ocasiões raras entra a fala existencial dos Arquitetos, restrita aos autômatos de Vharanor.

### Pool de falas por gatilho (rascunho)

**MVP a testar primeiro (mais simples, menos voz):** as falas continuam **certeiras** — cada linha bate com o gatilho e o resultado real daquele herói, igual à tabela abaixo. O que muda é só **quantas vozes tocam por evento**: cooldown **compartilhado** entre os dois heróis (não um por herói) e **turno alternado** decide qual dos dois herói fala daquela vez — Orc fala (com a linha certa pro que aconteceu com ele), próximo evento é a vez do Vampiro (também com a linha certa pro dele), mesmo que o evento em questão tivesse gatilho pros dois lados (ex.: leilão termina, teria linha de vencedor e de perdedor — só quem está na vez fala, com a linha que bate com o que aconteceu com ele). Ajustar o intervalo do cooldown só depois de sentir jogando — começar curto, cortar se ficar "muita voz".

Tabela de referência, gatilho → linha certeira por herói (a fonte das falas usadas no MVP acima):

| Gatilho | Orc (Azul) | Vampiro (Vermelho) |
|---|---|---|
| Interrompeu ritual do rival | "Não hoje, verme." | "Sua magia... que decepção." |
| Ganhou leilão (torre neutra ou evento) | "Meu ouro grande. Teu ouro pequeno." | "O ouro sempre encontra seu dono certo." |
| Perdeu leilão / foi interrompido | "Ah, isso doeu no orgulho." | "Uma noite ruim. Haverá outras." |
| Construção ou captura concluída | "Torre em pé! Eu bom construtor!" | "Mais um pedaço da noite, meu." |
| Profanou torre inimiga | "Tua torre chorou. Eu ouvi." | "Silêncio combina com você." |
| Roubou carga do gerador | "Isso agora é meu. Sempre foi." | "Obrigado pelo presente involuntário." |
| Foi vítima de roubo de carga | "Devolve! ...não devolve, eu pego de volta." | "Um erro que será corrigido." |
| Núcleo rival tomou dano grande | "Teu castelo treme! Bom!" | "Ouço as pedras cederem." |
| Próprio núcleo tomou dano | "Isso não foi nada! ...foi um pouco." | "Um arranhão. Nada mais." |
| Venceu evento aleatório (baú, gerador) | "Caiu do céu pra mim! Sorte minha!" | "O destino sabe reconhecer valor." |
| Evento ruim (meteoro etc.) caiu no rival | "Hahaha! Caiu em cima dele!" | "A noite escolheu um alvo. Não fui eu." |
| Grupo grande venceu um combate | "Eles caíram como árvores fracas." | "Elegante. Como deveria ser." |
| Início de partida | "Vou bater bastante hoje." | "Que comece a caça." |
| Manual (botão de emote, sem gatilho) | "Vem, se atreve." | "Estou observando." |

Rascunho pra validar tom — antes de gravar/gerar em lote (CapCut premium ou similar), vale ler tudo em voz alta com os dois heróis lado a lado pra garantir que a assimetria (burro-valentão vs. frio-aristocrático) fica clara mesmo fora de contexto.

### 9.5 Espaço físico no grid — brainstorm 2026-08-28

Com cada evento novo (relíquia, gerador, célula de atributo, rachadura, meteoro...) querendo nascer nas mesmas células neutras, o grid começa a ficar disputado. Alternativas discutidas, na ordem em que foram avaliadas:

1. **Zonas por tipo de evento, não mapa inteiro livre.** Cada tipo de evento fica restrito a uma sub-região própria (ex.: célula de atributo só nasce nas linhas de tropas, gerador só nas de construção), em vez de todos competirem pelas mesmas células neutras. Não aumenta o grid, só evita que dois eventos se sobreponham. **Candidata líder, junto com a opção 2.**
2. **Efeitos que não ocupam célula própria** (aplicado à célula de atributo — ver decisão em 9.2.1): o buff vira status no próprio herói, sem objeto plantado no mapa. Zera o problema de espaço para esse evento específico. **Candidata líder, junto com a opção 1.**
3. **Fila de eventos** (só um ativo por vez, o próximo sorteado após o atual resolver) — descartada por ora, mas fica registrada como reserva se 1+2 não bastarem.
4. **Aumentar o grid de verdade** — mais caro (mexe em footprint de torre, câmera, timing de `HERO_STEP_TIME`), deixado como último recurso.
5. **Reaproveitar espaço já existente em vez de criar zona nova** (ex.: rachadura na rota, seção 9.1) — não resolve o mesmo problema que 1/2/3 (esse é sobre eventos "de zona neutra"), mas é o mesmo princípio aplicado às lanes: em vez de pedir célula nova, usa a lane que já existe e faz a tropa desviar. Por isso virou a favorita entre as variações da seção 9.1.

**Ideia separada do usuário, ainda em aberto: remover o `RightDock` (painel de ações do P2 na `MatchHUD.tscn`) para ganhar espaço físico de tela**, já que Feint/Capturar/Profanar/Interromper hoje são acessíveis clicando direto no alvo (seção 4, "Menu contextual das torres") — os botões do dock são redundantes com esse menu. Ressalvas antes de decidir:
- O dock não é só botões de ação: também mostra **ouro, HP do núcleo e o toggle de velocidade** — nenhum desses tem hoje outro lugar na tela. Remover o dock inteiro exige achar uma nova casa pra esses três, não só cortar os botões.
- O jogo é local (P1 esquerda / P2 direita na mesma tela) — o `LeftDock` do P1 provavelmente precisaria do mesmo tratamento por simetria, não só o da direita.
- Maior incógnita: o usuário quase não testa em celular, e o menu contextual como única forma de agir depende de o jogador **descobrir** que dá pra tocar no alvo — sem o dock ensinando a affordance por presença constante na tela, isso pode ficar menos óbvio em telas pequenas, não mais. Recomendação: testar num build mobile antes de cortar, ou cortar só os 4 botões de ação (mantendo ouro/HP/velocidade em algum lugar) como primeiro passo, mais seguro que remover o painel inteiro de uma vez.

## 10. Paleta de cores

Já usada no jogo inteiro, HUD incluso (ver `BLUE`/`RED`/`GOLD`/`NEUTRAL` em `scripts/arcane_feint_match.gd`) — registrada aqui pra não ficar só implícita no código.

- **Azul (P1):** `#54C9FF`
- **Vermelho (P2):** `#FF6579`
- **Dourado (destaque/ouro):** `#FFD36B`
- **Roxo neutro:** `#C9A8FF`
- **Fundo dos painéis:** `#0E0716` (rgba 0.035, 0.025, 0.085)
- **Fundo da barra de vida (vazia):** `#1E1730`

Para pixel art do jogo, estas cores são âncoras da [paleta-mestra](paletas/PALETA_MESTRA.md), que expande cada cor principal em sombra, meio-tom, base, luz e brilho e inclui rampas compartilhadas para materiais. A paleta importável fica em `paletas/arcane_feint_master.gpl`; as artes novas e revisadas devem usá-la mantendo poucos tons por material.

### Tints das tropas especiais

Usadas nos swatches do seletor de torre, marcando cada arquétipo enquanto a arte própria não existe:

- **Orc Furioso** (melee especial azul): `#FF9D45`
- **Caçador Orc** (alcance azul): `#8FD97A`
- **Gnoll de Pedra** (especial azul): `#C9A8FF`
- **Perseguidor Vampírico:** `#7A1030`
- **Matriarca Vampírica:** `#B0083F`
- **Enxame de Morcegos:** `#6A5ACD`

## 11. Elenco de heróis — Rascunho A (decidido em 2026-08-20, ainda não implementado)

Cada herói tem exatamente **4 tropas**, uma por slot de torre (`melee_base`/`melee_especial`/`alcance`/`especial`). Cada tropa usa uma pasta de arte **própria e inteira** (`Nome1/Nome2/Nome3` em `tilesets/enemys/`) — as 3 variantes da pasta viram os **3 níveis daquela tropa** (sobe junto com o nível da torre que a gera), nunca duas tropas dividindo a mesma pasta. "Tribo" aqui é tema, não criatura repetida — dá pra misturar famílias diferentes debaixo de uma identidade comum (ex.: o Vampiro é um time de mortos-vivos, não 4 vampiros).

Isso define o roster de tropas por herói; cada especial é propriedade do herói indicado e não uma cena emprestada de outro conjunto.

| Herói | melee_base | melee_especial | alcance | especial |
|---|---|---|---|---|
| **Vampiro / Mortos-Vivos** | Zombie | Ghost | Vampire | Beholder |
| **Horda Orc** | Orc | Gnoll | Goblin | Golem *(construto de cerco da horda)* |
| **Natureza / Pântano** | Ent | Lizardman | Plant | Mushroom |
| **Infernal / Amaldiçoado** | Demon | Skeleton *(ossos amaldiçoados)* | Imp | Lich |
| **Slime** | slime-padrao | slime-melee-elite | slime-ranged | slime-boss_especial |
| **Religiosos** | Monks (Mon1k) | Monks (Mon2k) | Priest | Líder |
| **Reino Humano** | Swordsman 1-3 | Swordsman 4-6 | Rat *(batedor de guerra — encaixe mais forçado)* | Swordsman 7-9 |

As cenas das especiais seguem esse mesmo dono: `Torre_Vampire_Especial.tscn`
é a torre do Vampire e gera `beholder_vampire` (Beholder);
`Torre_Infernal_Especial.tscn` é a torre do Infernal e gera `lich` (Lich).

7 heróis, 28 tropas, todas as pastas soltas usadas — nada sobrando neste rascunho.

### Ficou de fora do Rascunho A

- **`Religiosos_4_chars/Cultistas`** — só 1 variante (não tem `Cultista2`/`Cultista3` pra virar 3 níveis); Monks/Priest/Líder já fecham os 4 slots do herói Religiosos sem ele.
- **`Criados/BackSmith`, `Criados/Herbalista`, `Criados/summons` (bird/cat), `Criados/projeteis`** — pasta inteira de fora. Backsmith e Herbalista não têm pose de ataque nem de morte (só Idle/Walk); haveria solução (fade em vez de sprite de morte, igual decidido pros Religiosos), mas não entrou nesta rodada.
- **`tilesets/enemys-1`** — pasta vazia, lixo de extração de zip, sem conteúdo.

Nenhuma pasta sobra pra um 8º ou 9º herói sem repetir alguma já usada acima (ver Rascunho B, ainda não escrito aqui).

## 12. Mapas: flancos de topo e rodapé (2026-08-24, várias rodadas no mesmo dia)

O tabuleiro tem 8 índices de fileira hoje (0-7). Os dois extremos (0 e 7) são
flancos que só entram no jogo se o mapa escolhido os ligar — o mapa clássico
usa só as fileiras 1-6 (as mesmas 7 fileiras de sempre, renumeradas). A tela
de escolha de herói tem um botão **MAPA** com três opções
(`MatchConfig.map_lanes`):

- **1 — Rota Central.** Mapa clássico. Só as duas rotas centrais existem.
- **2 — + Rodapé.** Abre um flanco na zona de baixo (fileira 7).
- **3 — + Rodapé e Topo.** Abre TAMBÉM um flanco espelhado na zona de cima
  (fileira 0) — pedido do usuário: "criar um novo grid horizontal... vai
  ficar acima da primeira linha, perto do 3x". Não existe modo "só topo": o
  flanco de cima só aparece junto com o de baixo.

Cada flanco é alimentado só pela LINHA que o jogador MIROU ao construir (não
a zona inteira, não a âncora final da torre):

| Fileira mirada | Grid (1-based) | Lane |
| --- | --- | --- |
| Núcleo (1 por batida, fixo) | — | rotas centrais, sempre — nunca um flanco |
| 0 | grid 1 | **topo** (só no mapa 3; senão central superior) |
| 1 | grid 2 | central superior |
| 2 | grid 3 | *(rota, não constrói aqui)* |
| 3 | grid 4 | *(rota, não constrói aqui)* |
| 4 | grid 5 | central inferior |
| 5 | grid 6 | **rodapé** (só nos mapas 2/3; senão central superior) |
| WAVE paga pelo jogador | — | rota escolhida, flancos incluídos quando ativos |

As duas zonas são simétricas desde esta rodada: em cada uma, a linha colada
ao CENTRO sempre alimenta a rota central mais próxima; a linha colada ao
FLANCO alimenta o flanco quando ele existe, e cai de volta pra rota central
superior quando esse flanco está desligado (mantém o comportamento clássico
de sempre nesse caso).

**Linha mirada ≠ âncora da torre.** Uma torre de 1 célula no nível 1
(melee_base/melee_especial) ancora exatamente onde o jogador clicou, então as
duas coincidem. Alcance e especial já nascem com 2 células de altura e a
âncora delas SEMPRE cola na linha colada ao centro da zona (ver
`tower_system._tower_anchor_row`) — sem guardar a linha mirada separadamente,
essas duas nunca teriam a mesma escolha que a melee tem. Por isso
`game.tower_feeder_row` guarda, por torre, a linha que foi mirada no momento
da construção (`queued_order.feeder_row` pro jogador, `game.ai_tower_feeder_row`
pra IA) — é ela, não a âncora, que `tower_system._tower_reinforcement_lane_pool`
usa pra decidir a lane.

Durante a colocação de uma torre nova, um indicador aparece NA PRÓPRIA lane
(mesmo x do pé da torre, y da lane): uma tropa parada (frame idle congelado,
do mesmo tipo que a torre vai reforçar) com uma setinha na frente apontando
pra onde ela vai andar (ver `match_renderer._draw_tower_placement_lane_hint`).
Sem texto — o usuário pediu pra tirar. Usa a linha SOB O MOUSE diretamente
(não espera a âncora resolver), então já mostra o resultado certo pra
alcance/especial antes mesmo de confirmar a construção.

**Geometria (2026-08-24, ao abrir o flanco de topo).** Adicionar uma fileira
ACIMA da 0 antiga exigiu renumerar TODAS as fileiras do tabuleiro em +1 (a
fileira 0 antiga virou 1, a antiga rodapé/6 virou 7, etc.) — ao contrário do
rodapé (que reaproveitou uma fileira 6 que já nascia morta), não existia
espaço morto acima da fileira 0 antiga pra simplesmente "ligar". `ORIGIN.y`
desceu de 16 pra -16 na mesma proporção, então o mapa clássico ocupa
EXATAMENTE os mesmos pixels de antes — só o índice numérico de cada fileira
mudou, nada visual pra quem nunca liga os flancos. `CAMERA_Y_BOTH_LANES` é o
enquadramento novo pro mapa 3 (board mais alto dos dois lados).
**Pendente:** a arte do chão (`TileMapLayer "chao"` em `scenes/cena1.tscn`)
ainda não cobre a fileira 0 nova — hoje é só a faixa azul decorativa acima do
tabuleiro. O código já lê/desenha/permite clique nessa fileira quando o mapa
3 está ativo; falta o usuário pintar o piso ali no editor (regra do projeto:
usuário cria a cena, Claude faz o código).

Consequência de design (pedido do usuário): cada flanco vira um **xadrez de
posição**. Se o adversário constrói qualquer torre mirando a linha colada num
flanco, a única resposta é mirar a mesma linha também — e cada torre ali é
uma torre a menos empurrando a rota central daquele lado. Os flancos nascem
vazios: só existem na partida se alguém investir neles.

A IA acompanha (`tower_system._ai_tower_foot_rows`): se o jogador tem mais
torre MIRANDO a linha de um flanco do que ela (`_row_tower_count`, que lê
`tower_feeder_row`, não a âncora), ela passa a mirar essa mesma linha primeiro
— ela não compra WAVE, então sem isso o flanco seria de graça pro jogador.
Checa o rodapé antes do topo só por ordem de prioridade interna.

Ver `_apply_map_layout()` em `scripts/arcane_feint_match.gd` — é o único lugar
que decide o layout; o resto do jogo lê `troop_lanes`, `min_active_row`,
`inactive_row`, `footer_lane_active` e `top_lane_active`.

## 13. Exército Slime — identidade e mecânicas (2026-08-26 a 2026-08-28)

Enquanto Orc = força bruta + buffs, Vampiro = swarm + dreno de vida e
Infernal = fogo + DOT, o **Slime é corrosão + multiplicação**: ele nega o
que o inimigo construiu (ácido come escudo/DEF) em vez de furar com dano
puro, controla espaço (gruda/atrasa) e nunca "acaba" de verdade (divide em
vez de só morrer). Nenhuma das 4 peças do Slime dá buff a aliado — isso foi
removido de propósito (era herança copiada do Orc, ver abaixo). Pontos que
importam pra quando a arte entrar:

### Tropas

- **Slime Padrão** (melee_base) — a ÚNICA que se divide (Elite/Distância/
  Chefe não têm essa habilidade). Ao morrer, cada membro vira 2 filhotes.
  A arte do filhote precisa sair em **50% do tamanho** do original — é como
  o jogo avisa "isto é fruto de uma divisão" sem efeito novo (já
  implementado via escala de nó, `TroopVisuals.SLIME_SPLIT_VISUAL_SCALE`).
  Os dois filhotes nascem em fileiras opostas (um puxa pra cima, outro pra
  baixo) pra nunca ficarem visualmente empilhados no mesmo pixel.
  **Cascata por nível do reforço**: nível 1 divide 1x (2 filhotes); nível 2
  deixa os filhotes dividirem de novo (4 no total); nível 3 mais uma vez
  (8 no total). Vida e ataque de cada filhote caem pela metade a cada
  divisão (composto — 8 filhotes de nível 3 somados valem a vida/ataque de
  1 slime original), então nível 3 pode literalmente encher a lane com uma
  poeira de 8 corpinhos minúsculos — bom pra ter em mente pro tamanho/
  legibilidade da arte em campo cheio.
- **Slime Elite** (melee_especial) — bate e aplica "corroído" (ácido) no
  alvo. Ácido agora empilha: cada golpe soma 1 stack até 4, e o
  enfraquecimento do golpe do corroído cresce aos poucos (10% por stack,
  até 40% no stack máximo) em vez de bater os 40% de uma vez só no primeiro
  golpe. Funciona contra QUALQUER herói (não só Orc): mesmo sem escudo pra
  derreter, o ácido já suspende a redução de armadura permanente do alvo e
  enfraquece o golpe dele.
- **Slime à Distância** (alcance) — cospe poça que gruda ("grudado"): anda e
  bate mais devagar. Agora também causa dano baixo em tique (1 de dano a
  cada 0.5s) enquanto o alvo estiver em cima da poça — não é mais só
  controle, machuca um pouco também. Sem stack (não empilha, só renova o
  prazo).
- **Slime Chefe** (especial) — drena vida, reparte com vizinhos o dano que
  recebe (aura), e engole aliado ferido (nunca com vida cheia) pra se
  curar. Design aprovado como está, sem pendência.

### Torres

As 4 seguem a mesma identidade das tropas (dividir/corroer/grudar), e
NENHUMA delas dá buff a aliado — isso foi removido em 2026-08-28 porque
era herança copiada direto do Bastião/elite melee do Orc:

- **Poça Pegajosa** (melee_base) — só gruda todo inimigo no alcance. Não
  tira HP, não veste ninguém.
- **Cuspidor Ácido** (melee_especial) — dano + ácido no inimigo mais perto.
  Não arma mais nenhum aliado.
- **Catapulta de Gosma** (alcance) — bola que explode em área: dano +
  grude em todo mundo dentro do raio.
- **Núcleo Gelatinoso** (especial) — acerta todo mundo no alcance da torre
  de uma vez (mostra o próprio raio ao disparar) e cospe mais Slime Padrão
  em campo — que por sua vez se divide ao morrer, fechando o loop do
  exército.

Referência de código: `scripts/towers/slime_tower.gd`,
`scripts/troops/troop_abilities.gd` (Divisão/Chefe),
`scripts/troops/troop_combat.gd` (status genéricos `corroido`/`grudado`),
`scripts/data/troop_registry.gd` (stats das 4 tropas), `scripts/data/
tower_stats.gd` (stats das 4 torres).

## 14. Empate no meio, eventos arcanos e a Forja (2026-08-29)

### 14.1 O problema: o "elástico" do meio de campo

Depois de remover o sistema de pelotão e retrabalhar HP/dano (ver a memória
`project-arcane-feint-no-squads-2026-08-29`, fora deste doc), apareceu um
problema de fim de partida: no turno 78, jogando **bem** contra uma IA fraca —
evoluindo, profanando, cancelando — o jogador conseguia empurrar a linha uns
**2 grids** e ela **voltava pro meio** sozinha. O jogo não terminava.

**Diagnóstico (aceito pelo usuário):** o sistema tem uma força restauradora
embutida. Reforço nasce na borda de cada lado e **caminha** até a frente. Quem
empurra afasta a própria linha do próprio spawn → a ponta chega mais rala e
mais fraca. O inimigo, empurrado pra trás, fica **mais perto** do spawn dele →
reforço mais denso e mais rápido. Quanto mais você empurra, mais forte fica a
defesa dele e mais fraca a sua ponta. O meio é um ponto de equilíbrio que se
autocorrige. Efeitos **temporários** (evoluir/profanar/cancelar) não quebram
isso — passou o efeito, o elástico traz de volta.

A conclusão de design: para o jogo andar, precisa de mecânicas em que **vencer
a briga deixa você mais forte** (feedback positivo, limitado) e de um relógio
que force o fim.

### 14.2 O que foi feito — 1ª leva anti-empate

- **Investida pós-vitória.** Um corpo de **linha de frente** (porrada/elite)
  que estava travado brigando e fica sem bloqueio (o inimigo da frente caiu)
  ganha um tranco: corre ~1,6s a ~1,7x da marcha, **ignorando a formação**,
  antes do próximo reforço inimigo tapar o buraco. Vencer o duelo vira
  **terreno**. Não dispara pra quem está perdendo (morre antes de
  "desbloquear"). `POST_WIN_*` em `scripts/troops/troop_movement.gd`.
- **Profanar 3 → 4 turnos** (`PROFANAR_BEATS`). Reforça a seção 4: uma torre
  selada não atira **nem gera reforço** enquanto o selo dura — 4 turnos sem
  reforço num lado fazem a linha andar pra lá sozinha.
- **Torre neutra do meio dá buff de lane** (ver 14.4).

**Rejeitado / adiado nesta rodada:**
- *Linha de spawn avançada* (reforço nasce na frente da sua linha, não na
  borda) — resolveria o elástico na raiz, mas mexe demais em estrutura recém
  mexida. Guardado.
- *Debandada por número* (minoria 2:1 entra em "medo" e recua) — rejeitado.
- *Relógio de morte* (tropa além do meio tira vida do núcleo inimigo por
  turno, escalando com o turno) — **boa ideia, adiada**: é controle de
  território, entra depois dos eventos arcanos.

### 14.3 Eventos arcanos — Apagão (e o Surto, guardado)

Na mesma família da Relíquia (§9.1.1). **Só o Apagão está ligado hoje**; o
Surto ficou guardado no código (o aviso dele não explicava nada e havia coisa
demais acontecendo junto). `TowerSystem._tick_arcane_events` / `_tick_blackout`.

**Agenda do Apagão (revista 2026-08-30).** Contador regressivo em cima da
**mesma célula de evento da relíquia** (`blackout_cell == MapEventSystem
.event_cell()`): o primeiro cai na virada `BLACKOUT_FIRST_BEAT` (20) e daí em
diante a cada `BLACKOUT_CYCLE_TURNS` (12) — **20, 32, 44, 56…**. O marcador e o
número **só aparecem nos últimos `BLACKOUT_WARNING_TURNS` (3) turnos**; fora
dessa janela o contador roda invisível e a célula fica livre pra relíquia.
(Dois bugs corrigidos no mesmo dia: o contador nascia em 3 e ficava desenhado
desde a virada 0, disparando o primeiro apagão na virada 3, antes de existir
torre pra desligar; e o marcador morava no centro do tabuleiro, o que o fazia
parecer outra coisa e ainda deixava dois eventos aparecerem juntos na tela.)

**Ele é O EVENTO** (pedido do usuário): exige o palco só pra si. Nas três
viradas em que ele fala — chegada do marcador, último aviso e disparo — se uma
relíquia/célula está acesa ou a Forja sobe de nível, a contagem segura e o
apagão inteiro escorrega uma virada; e essas viradas ficam marcadas em
`game.event_stage_beat`, onde nenhuma relíquia nasce.

**Ele é um evento de mapa como os outros (2026-08-30).** O usuário reclamou que
"aparece o contador, mas é apenas um número, não explica; quando chega em zero
vem a SURPRESA". Então o apagão ganhou a mesma gramática da relíquia e da
célula:

| Virada | O que acontece |
|---|---|
| `-3` (chegada) | Marcador `scenes/events/apagao.tscn` nasce na célula, **o tempo para**, letreiro "APAGÃO EM 3 TURNOS", som de evento |
| `-2` | Só a contagem no marcador + plaquinha "APAGÃO" |
| `-1` | Plaquinha vira **"TUDO SE APAGA"** (vermelha) + aviso flutuante |
| `0` | Zumbido, **passa-baixa de 3 kHz no bus Master** (o mundo abafa), congelamento com zoom/P&B, letreiro **APAGÃO TOTAL**, onda de choque, e **todas as torres esmaecidas com um X vermelho** pelo turno inteiro |

A contagem é desenhada em cima do Area2D `contagem` que existe dentro da cena,
então mover o número é arrastar o nó no editor.

**O que o apagão NÃO desliga: as torres de suporte.** Ele sempre foi "só o tiro
cala" — mas o Bastião e o Brutamontes do Orc não atiram, eles *vestem* e
*armam* a tropa, e essa é a identidade inteira do exército. Silenciá-los apagava
o Orc, não a defesa dele. Durante o apagão as duas melee de todo herói (menos o
Infernal, cujas melee miram o inimigo) rodam em modo `buffs_only`: escudo e arma
saem, ricochete/soco/invocação/área não.

- **Apagão Total** (`arcane_blackout_beats`). Por **1 turno, nenhuma torre
  atira** — fila genérica, canhão do Vampiro, cast do Beholder, tudo; os
  relógios de tiro congelam junto pra não sair uma salva sincronizada quando
  volta. **Os reforços continuam saindo** — só o tiro cala. Um jolt curto: por
  um turno é tropa contra tropa no meio, quem está melhor posicionado ganha
  terreno.
- **Surto Arcano** (`SURTO_PROFANE_BEATS`, 3 turnos). Sela — profanação cheia,
  sem tiro e sem reforço — a **torre mais forte de CADA lado** + o cluster das
  **8 vizinhas** dela. Simétrico de propósito (pedido do usuário: "se desliga a
  dele, desliga a minha mais forte também"). "Mais forte" é determinístico e
  previsível olhando o tabuleiro: **maior nível → mais perto da coluna central
  → construída primeiro**. Só torre construída (não a neutra, não capturada —
  mesma regra do Profanar). Por mirar a torre mais evoluída, é um freio
  automático em quem empilhou fortaleza (turtle), tendendo a ajudar quem está
  atrás. Aviso: anel dourado pulsante nas torres marcadas, 1 turno antes.

#### 14.3.1 O GERADOR — a interação do apagão (2026-09-03)

**A queixa:** *"o player deve interagir com o evento pra se defender do
apagão... pra não ficar passivo o jogo todo"*. Até aqui o apagão era o único
evento de mapa **sem verbo nenhum**: o contador corria, o mundo congelava três
vezes e o jogador assistia. E como as torres religam sozinhas 1 turno depois,
não havia nem o que "tomar" — o que faltava era poder **escapar** dele.

**A regra é a gramática que os outros eventos já tinham** (pedido explícito:
*"tem que ser algo padrão... olha pro evento de WAVE DUPLA: quando eu clico
lá, no turno seguinte eu tenho wave reforçada"*). Nenhuma mecânica nova, nenhuma
interação com torre — só a célula do evento passando a valer alguma coisa:

| Situação na virada em que o apagão cai | Resultado |
|---|---|
| Só o herói AZUL foi até a célula | as torres AZUIS atravessam o apagão atirando; as vermelhas apagam |
| Só o VERMELHO foi | o espelho disso |
| Os DOIS foram | abre o **leilão secreto** de sempre; quem vence fica aceso |
| **Ninguém foi** | **apaga os dois**, exatamente como era antes |

A última linha é o que dá peso à célula: ignorar o evento tem preço, e a
pergunta da rodada vira *"vale a virada do herói pra manter minhas torres
acesas?"*. O freio continua sendo o custo de oportunidade — as batidas gastas
andando até o centro são batidas que não empurraram um ritual do outro lado.

**Agenda** (encaixada nas 3 viradas de aviso que o apagão já tinha):

| Virada | O que acontece |
|---|---|
| `-3` | marcador acende + congelamento de sempre, **e a célula fica clicável** |
| `-2` | herói a caminho (a "virada de folga" da relíquia vale igual aqui) |
| `-1` | resolve: quem está do lado leva; os dois, leilão secreto |
| `0` | o apagão cai — só o lado que religou continua atirando |

**Implementação** (`scripts/events/blackout_shield.gd`). O evento vive no
**mesmo slot `game.map_event`** da relíquia/célula, com um prêmio de tipo novo
(`"blackout_shield"`), então clique, caminhada, `stand_cell`, adjacência,
leilão, arco elétrico, retrato online e IA já funcionam sem saber que ele
existe — o arquivo novo só carrega o texto, o som e o efeito. O efeito é uma
linha de estado: `game.blackout_immune_team`, lida por `game.blackout_hits
(team)`.

**O apagão deixou de ser global.** Os quatro pontos que perguntavam
`arcane_blackout_beats > 0` agora perguntam **pela torre**: tiro
(`TowerCombat`), buff das torres de suporte, esmaecimento + X
(`_update_disabled_tower_fx` / `_draw_sealed_tower_marks`) e **luz**
(`MatchLightingSystem`) — metade do mapa às escuras e a outra metade com as
tochas acesas é a leitura mais imediata de quem venceu a disputa.

### 14.4 A Forja Abandonada — a torre neutra do meio, redesenhada

**O motivo real (a fala do usuário que destravou o redesign):** *"eu nunca vou
evoluir a torre neutra gastando tempo, dinheiro e podendo ser cancelado ainda —
porque se eu upar, o oponente pode capturar ela e o meu ouro e tempo gasto vão
ficar pra ele."* Investimento que o rival pode **tomar de você** é investimento
de EV negativo. Por isso ninguém upava a torre neutra e ela era "uma torre
qualquer" — a disputa dela não valia nada.

**A solução:** a torre neutra **evolui sozinha** — +1 nível a cada 6 turnos até
o teto 3 (`_tick_neutral_tower_evolve`, `NEUTRAL_TOWER_EVOLVE_INTERVAL`). Some o
problema do "paguei e roubaram", e sobra só a disputa — que é o que se quer.

**Regra de design que o usuário fixou:** ela **não pode decidir o jogo
sozinha** — "é reforço, não juiz". Então **nada de dano de núcleo**. Segurar a
Forja só amplifica o seu exército:

- **Buff de lane inteira** que escala com o nível que a Forja atingiu:
  nível 1 → +1 ataque, ×1,15 marcha · nível 2 → +1 / ×1,20 · nível 3 → +2 /
  ×1,25. (`_central_tower_bonus_team` em `troop_combat.gd`.)
- **Reforços nascem +1 nível** (teto 3) enquanto a Forja for sua **e** já
  estiver no nível 2+. No nível 1 é só o buff de lane + a martelada.
- **A martelada.** Capturada, o ferreiro autômato alterna `idle` ↔
  `martelando`; mira o inimigo mais próximo na faixa central (5 grids), e no
  5º frame da animação cospe uma **fagulha em brasa** — dano leve (2/3/4 por
  nível) + deixa o alvo "queimando". Sem dono, a Forja fica dormente (só evolui
  e dá... nada — o buff exige dono).

**Identidade visual:** a cena `scenes/torres/torre_neutra_forja.tscn` usa a
arte de ferreiro + forja do pacote *blacksmith-house* (Craftpix); a fagulha é
placeholder de partícula (`Projectile_Forja.tscn`) trocável por sprite depois.
Código do comportamento: `TowerSystem._update_forge_tower` e vizinhas
(`_forge_strike`, `_forge_launch_cinder`, `_forge_reinforcement_bonus_team`).
Constantes de tuning: `FORGE_COOLDOWN`, `FORGE_SWING_DURATION`,
`FORGE_HIT_FRAME`, `FORGE_GRID_RANGE`, `FORGE_DAMAGE_BY_LEVEL`.

### 14.5 Ainda na mesa (conversado, não feito)

- **Assimetria de território inimigo** — apontada pelo usuário como a raiz: em
  território inimigo você não tem torre nenhuma e ele tem **todas** metralhando
  a ponta do seu push, mais as tropas dele. Ideias discutidas: tropa além do
  meio toma **dano de torre reduzido** (resistência de cerco); **massa** de
  tropas encostada numa torre inimiga a **suprime** por 1 batida (assalto);
  torre **capturada reforça da própria posição** (versão localizada da "linha
  de spawn avançada" rejeitada acima).
- **Relógio de morte** (§14.2) — dano de núcleo pra tropa além do meio,
  escalando com o turno. Garante que a partida termina mesmo num jogo apertado.
- **Forja nível 2/3 sem arte** — o código sobe os stats, mas a cena só tem o nó
  `nivel1`; falta a arte de `nivel2`/`nivel3` (nós `Nivel2`/`Nivel3`).
- **5 objetivos neutros aleatórios por partida** — a Forja é o primeiro de um
  pool. Vira um registro `{id, cena, células candidatas, efeito}`, sorteia N
  por partida perto da linha central; a fiação de auto-evoluir/capturar/buff já
  generaliza (troca "qual efeito" por um lookup no id). O estado interno da
  Forja (`_forge_cooldown_left`, `_forge_swing`) precisa virar dict por-célula
  quando houver pool.
- **EMP mirado por corrida de herói** — 2º evento arcano cogitado: marcador
  numa torre, quem chega primeiro com o herói escolhe qual torre inimiga (+
  vizinhas) estourar. Adiado — a versão simétrica automática (Surto) veio
  primeiro.

## 15. Fase de Revelação — a pausa no início da virada (2026-08-29)

### 15.1 O problema

Reportado pelo usuário: **depois da virada ~70 ele começa a perder o herói de
vista** e não sabe mais o que está acontecendo. O diagnóstico não foi só
velocidade — foi **quantidade**: nessa altura da partida o tabuleiro tem torres
dos dois lados, tropa em duas lanes, fogo, projétil e partícula, tudo
disputando o olho ao mesmo tempo. O herói vira mais um sprite no meio.

Junto veio uma questão de gênero: *"quando eu comecei esse jogo não foi pra
pensar rápido, foi pra pensar com inteligência e jogada certa"* — o turn-based
estava se perdendo.

### 15.2 A solução

Uma pausa de **3 segundos no começo de cada virada**, em que o mundo inteiro
para (`Engine.time_scale = 0`, o mesmo congelamento dramático do INTERROMPER e
da RELÍQUIA, com `kind = "reveal"`), o tabuleiro **escurece**, e só as duas
INTENÇÕES ficam acesas.

Por herói, na ordem em que aparecem na tela:

1. **Anel de chão na cor do time** sob o herói — com o resto apagado, é o único
   ponto aceso; é a resposta direta ao "perco o herói de vista";
2. **Linha tracejada** que *se desenha* do herói até o alvo, com os tracinhos
   marchando na direção da marcha;
3. **Alvo piscando** — o *footprint inteiro* da torre, não só a célula âncora;
   numa construção nova, o footprint que a torre **vai** ocupar;
4. **Anel de ritual** ("castring") pulsando no destino;
5. **Placa com o nome da ação** ao lado do herói: etiqueta pequena (`VOCÊ` /
   `INIMIGO`), o verbo grande (`CONSTRUIR TORRE`, `CAPTURAR TORRE`,
   `PROFANAR TORRE`, `INTERROMPER`, `ENVIAR WAVE`…) e o destino embaixo.

O azul acende primeiro, o vermelho `REVEAL_STAGGER` depois: revelar os dois no
mesmo instante vira um cartaz de duas colunas e o olho não sabe onde pousar; em
sequência vira leitura — *"eu vou ali… ele vai lá"*.

A câmera fica **parada no repouso**. Chegou a ter uma inclinação/zoom leve na
direção da ordem revelada; foi removida no mesmo dia a pedido do usuário —
puxando pro lado de uma das ordens, o outro herói saía de vista, e a pausa
existe justamente pra ver **os dois**.

O véu tem **buracos**: as células do alvo de cada ordem e a área dos dois
heróis recebem só 22% do escurecimento. Sem isso a pausa apagava a arte que ela
mesma estava anunciando — em particular a **torre nascendo pequenininha e
crescendo** durante o ritual de construção, que mora num nó do mundo e ficava
por baixo do véu bem nos 3 segundos em que o jogador olha pra aquela célula.
Com os buracos, a pausa vira de fato um holofote.

### 15.3 O que isso NÃO é

**Não é o banner com OK removido em 2026-08-18** (a "despoluição do ritmo").
Aquilo era um popup pedindo clique pra contar algo que o jogador já sabia. Aqui
ninguém aperta nada, a pausa acaba sozinha, e o que ela mostra é justamente a
informação **nova** da virada — a única que o jogador não tinha como já saber.

Três travas garantem que ela nunca vira o "travado" que o usuário odeia:

- **Virada sem ordem nova nenhuma** → a pausa encolhe pra
  `REVEAL_SECONDS_QUIET` (1,1s);
- **Botão 3x ligado** → a pausa cai pra 40% (`REVEAL_FAST_SCALE`), porque quem
  apertou está pedindo pressa;
- **ESPAÇO/ENTER** cortam a pausa na hora. De propósito **não** é o clique: a
  pausa é o momento em que o jogador planeja a ordem seguinte, e clicar no
  tabuleiro precisa continuar sendo "mirar minha ação".

Fica desligada no **TUTORIAL** (a faixa de instrução já segura o mundo no tempo
dela), no **cliente online** (que não simula nada), com **leilão aberto**, e
sempre que já houver um congelamento rolando — INTERROMPER e RELÍQUIA são mais
importantes que a revelação e ganham a vez.

### 15.4 A revelação e o blefe

O verbo de um **FEINT lê exatamente igual à ação de verdade** (`REVEAL_VERBS`),
mesma regra que `_public_project_name` já aplicava no texto da HUD. Isso não é
descuido — é o coração do jogo ganhando palco: são os 3 segundos em que você
olha `CAPTURAR TORRE` na tela do inimigo e tem que decidir se acredita.

Única exceção: o blefe do **próprio jogador** aparece marcado (`VOCÊ • BLEFE`,
em âmbar). Ninguém precisa blefar contra si mesmo.

### 15.5 A outra metade: "o que aquele herói está fazendo lá parado?"

Quando um herói **não** recebeu ordem nova, a revelação mostra o **ritual em
andamento** dele — alvo, nome da ação e o progresso `N/2`, com a etiqueta
`EM ANDAMENTO`. Essa é a metade menos óbvia do motivo da pausa existir: na
virada 70 o jogador perde o fio do que cada herói está fazendo, e agora ele lê
isso uma vez por turno sem precisar caçar a barrinha no meio do tabuleiro.

### 15.6 Como está implementado

A virada foi **partida em duas**: `_start_beat()` escolhe e revela as ordens e
para ali; `_resolve_beat()` (relíquia, barras de ritual, spawn de torre, renda —
tudo o que sempre houve) só roda quando a pausa termina, chamado pelo `_process`
no frame em que descongela. `beat_resolve_pending` é o elo entre as duas
metades; sem pausa (tutorial, online, teste) as duas rodam na mesma chamada,
exatamente como antes.

O desenho mora em `MatchRenderer._draw_order_reveal`, chamado por
`world_alert_overlay` **por último**: o véu escuro precisa cobrir tudo o que já
foi desenhado, e os rótulos ficam por cima do próprio véu só porque saem depois
na mesma `_draw()`.

Som: `AudioManager.play_ui("RevelarOrdem")` a cada herói acendendo. **Falta
criar o nó `UI/RevelarOrdem`** em `AudioManager.tscn` (mesmo formato dos irmãos
`Clique`/`Hover`/`VirouBatida`) — sem o nó, nada toca e nada quebra.

### 15.7 Ainda na mesa

- **Ouro do turno flutuando** durante a pausa — deixado de fora porque o número
  subiria bem em cima da placa da ação, competindo com o texto que a pausa
  existe pra fazer ler.
- **Ritmo como opção de menu** (Rápido / Tático). Hoje o 3x já serve de
  "rápido"; se a pausa incomodar em partidas longas, vira ajuste próprio.

### 15.8 Duas coisas que a revelação escancarou (2026-08-29, mesmo dia)

A pausa funcionou como um **detector de bug de design**: colocar o nome da
ação na tela toda virada tornou visível o que antes passava batido.

- **A IA andava em círculo.** O último fallback de `_choose_enemy_order` era
  `{"type": "move", "target": Vector2i(8, 4)}` — uma marcha até uma célula fixa,
  sem alvo e sem efeito. Em toda virada pobre o herói vermelho ia até (8,4),
  `_send_idle_hero_home` o trazia de volta e na virada seguinte ele ia de novo.
  Ninguém tinha percebido em meses porque não havia rótulo nenhum na tela. Agora
  a IA devolve `{}` e simplesmente passa a vez.
- **O evento de mapa não tinha nome na placa.** Mandar o herói buscar a relíquia
  ou a célula de atributo é, por dentro, uma ordem `move` comum — então a placa
  dizia só `AVANÇAR`. Agora lê `BUSCAR CÉLULA DE FORÇA` / `BUSCAR TORRE NÍVEL 2`,
  usando o **mesmo** `prize.label` que o marcador já mostra no tabuleiro.

## 16. Padrão de rótulo de ação no tabuleiro (2026-08-29)

Existiam dois estilos de aviso em cima do tabuleiro. O usuário escolheu um e
descartou o outro:

- **DESCARTADO** — caixa com fundo escuro, borda na cor do time e texto branco,
  dizendo a ação por extenso (`CASTANDO TORRE`, `CAPTURANDO TORRE`). Era o que
  `_draw_project` desenhava para o ritual vivo, via `_draw_world_tag`.
- **ADOTADO** — **uma palavra no gerúndio, com contorno, sem caixa**, na cor do
  time: `Construindo`, `Capturando`, `Evoluindo`, `Profanando`, `Roubando`,
  `Cancelando`. É o estilo que a Forja já usava no seu `Capturando`.

A implementação virou uma função só, `MatchRenderer._draw_action_word` — o ramo
não-boxed de `_draw_forge_word` foi extraído pra lá e os dois usam a mesma
coisa, pra o estilo nunca divergir de novo. O texto sai de
`ritual_system._project_action_word`, e **todo feint devolve a palavra da ação
real** (o blefe não pode se entregar pelo rótulo).

Desenhado pela `tower_badge_layer` (z 6), não pelo canvas do tabuleiro (z -1):
ali a palavra ficaria atrás da arte da própria torre que ela descreve — mesmo
motivo que já tinha mudado as marcas de `SELADA` de camada.

A caixa (`_draw_world_tag`) **continua existindo** e serve ao que não é ação em
curso: `SELADA N`, o `CANCELADO` riscado e os avisos flutuantes. São eventos e
estados pra ler uma vez, não um status permanente competindo com a arte.

A Forja central tinha um `Capturando` **próprio**, anterior a esse padrão. Com
a palavra genérica valendo pra todo ritual, ela passou a aparecer duas vezes na
mesma torre — a genérica junto da barra e a da Forja logo abaixo. Ficou só a
genérica; o `CAPTURÁVEL` da Forja continua, mas some enquanto alguém está
capturando, pra não competir com ela.

**Posição e camada** (ajuste fino, mesmo dia): a palavra fica **logo abaixo da
barra de progresso do CastRing** — acima dela brigava com a bandeira da torre
neutra, e embaixo palavra + barra leem como um bloco só de informação. A altura
da barra é **lida do nó vivo** (`BarBg` de `CastRing.tscn`, editável no editor),
nunca chutada: mexer na barra pela cena move a palavra junto. E ela desenha na
`world_alert_overlay` (z 10), não na `tower_badge_layer` (z 6), porque precisa
passar por cima da bandeira (`tower_flag_layer`, z 7).

**Z-index da barra** (mesmo dia): o nó raiz do `CastRing` continua no chão
(z 0 — o anel e as partículas ficam abaixo da torre e do herói, como pedido
antes), mas **BarBg/BarFill carregam z_index próprio na cena** (9 e 10). Como
`z_as_relative` é o padrão, eles somam ao 0 da raiz: a barra passa por cima de
torre, tropa, projétil, herói, selos e bandeira, **sem arrastar o resto do
efeito junto**.

**`CAPTURÁVEL` da Forja virou constante** (mesmo dia): antes tinha janela — 6s
na abertura e um pisco de ~1s no começo de cada turno, com fade-out, pra "não
poluir". Na prática quase nunca estava na tela na hora em que o jogador olhava
pra Forja, e "dá pra tomar essa torre" é informação que vale a partida inteira.
Agora fica enquanto a condição for verdadeira (some sozinho quando a torre é
capturada, quando o leilão abre, ou quando alguém está canalizando), com o mesmo
pisco de sempre.

## 17. O Hino — provocação musical (2026-09-02, implementado)

Terceira camada de provocação, acima do emote (seção 9.4, cosmético e livre) e
abaixo de nada — é a mais cara das três. Cada herói ganhou um nome próprio
(Zarak/Infernal, Gorlas/Orc, Lumali/Slime, Velara/Vampire) e uma trilha gravada
com o próprio nome repetindo em vocal, pro time rival ouvir. Ideia do usuário:
"o oponente ouve o nome do herói rival tocando — isso provoca mais".

**Como se casta:** dentro do leque do 5º botão do dock direito (EMOTE, ver
`EmoteSystem._open_flyout`) — NÃO tem botão próprio no dock. (1ª versão tinha
ganhado um 6º botão dedicado; o usuário rejeitou — "quem falou pra criar um 6º
botão na dock" — e pediu de volta o que já tinha dito antes: encaixar dentro do
leque de emote mesmo, ainda que isso misture uma ação que custa turno e ouro com
o que no resto do leque é 100% cosmético e de graça.) A entrada HINO aparece
sempre no leque, junto dos emotes equipados, com o custo escrito no próprio
botão. Tocar nela já sela a ordem sozinha, sem pedir clique no tabuleiro — só
existe UM alvo possível: a célula da Relíquia (ver `MapEventSystem.event_cell`,
o "único spot vazio" reaproveitado). O herói anda até lá e canta por 1 virada
(mesma barra de cast de qualquer ritual), custando `ANTHEM_COST` (30, mesmo
preço de Capturar/Profanar/Interromper — tomar a trilha da partida inteira não é
barato) — e é **cancelável pelo INTERROMPER**, igual qualquer outro ritual, o
que o usuário já esperava ("o P2 pode ficar bravo e cancelar, hehe").

**O que acontece ao completar:** o som de "timestop" do jogo (`CancelarZumbido`
— o mesmo zumbido usado no congelamento dramático do INTERROMPER/Apagão) toca
primeiro, como se o tempo parasse pra trocar de disco, e SÓ DEPOIS a trilha de
fundo da partida inteira troca pro hino do herói (`MusicManager.
play_hero_anthem`) — transição mais encorpada que um corte seco. Um NPC músico
(`res://scenes/NPCs/tocando.tscn`, tamanho de herói, tocando violão em loop)
nasce na célula da Relíquia e fica lá tocando enquanto o hino for daquele time —
o "quem está no palco agora" visual, sem depender de o herói ficar plantado ali
(ele volta pro posto normal depois do cast). E o nome do herói (ZARAK,
GORLAS...) estoura no centro da tela, mesmo efeito visual do popup de emote, só
que segurando mais tempo. A trilha **fica lá até alguém trocar de novo** — não é
um timer que volta sozinho, é a "briga de ego" que o usuário pediu: quem cantar
por cima rouba o microfone (e o músico) de volta. Enquanto alguém "é dono" do
hino, a troca automática Calma→Agressiva da trilha de ambiente fica suspensa
(`MusicManager._anthem_locked`).

**Metaprogressão:** eixo novo na tela de escolha de herói, logo abaixo do
loadout de Ultimate (`scripts/ui/hero_select/anthem_loadout_row.gd`) — mesma
moeda do Ultimate (vitórias com aquele herói, `ProgressionTuning.
anthem_unlock_wins`, curva própria). O 1º hino ("padrão") já nasce liberado;
as variantes seguintes (cada herói tem 2 a 4, tomadas diferentes gravadas no
Suno) destravam por vitória, cadeado + meta legível — mesma regra visual do
resto da metaprogressão.

**O grito do Ult:** cada herói também tem um clipe curto (`_Ultimate.mp3`)
tocado por cima da trilha atual no instante do golpe (`AudioManager.
play_hero_anthem_stinger`, chamado de `HeroUltimateSystem._begin`) — não troca
a trilha, só marca o instante.

**Fora do escopo desta 1ª leva:** só o time AZUL (jogador) casta hino — mesma
limitação que o Ultimate já tinha (`HeroUltimateSystem.TEAM == "blue"`). A IA
não responde com o hino dela ainda, e o modo ONLINE (`net_match.gd`) não tem a
ordem "hero_anthem" na tabela de tradução de clique do cliente — os dois ficam
de fora por ora, registrados aqui pra quando alguém quiser estender.

Catálogo de dados em `scripts/data/hero_anthems.gd` (mesmo molde de
`hero_ultimates.gd`); arquivos em `res://audio/Musicas/Herois/<Herói>/`.

## 18. A cena de vitória e as POSES (2026-09-04)

Quando a partida acaba, o painel de fim deixou de ser só um formulário de
"jogar de novo?". Três coisas acontecem juntas (`MatchUI._show_game_over_
screen`):

1. **O hino do vencedor toma a trilha** (`scripts/ui/victory_anthem.gd`) —
   mesmo encanamento do ritual de hino (seção 17), só que disparado pelo fim de
   partida. Foi o segundo palco que o hino ganhou: antes ele era uma jogada de
   meio de partida que custava uma ordem e dava pra nunca castar; agora a faixa
   escolhida no loadout também é a **sua música de vitória**, o que dá motivo
   pra escolher.
2. **O campeão ANDA até a tela.** Ele entra pela borda, do lado que ocupou no
   tabuleiro (azul pela esquerda, vermelho pela direita), marchando com a
   animação de walk.
3. **E dança em cima do menu.** Chegando, vira de frente, o nome dele aparece em
   fade e a pose de vitória entra em loop — o corpo transborda a borda de cima
   do painel, os pés dentro, o resto pra fora.

Arte: um `victory.gif` por herói, gerado no PixelLab. É a primeira animação de
**direção única** do jogo (só sul) — ela nunca aparece no tabuleiro, só aqui de
frente pro jogador; ver `_SINGLE_DIR_ANIMS` em
`tools/hero_sheets/gif_sheet_builder.py`. Montagem em
`scripts/ui/victory_hero_stage.gd`.

### 18.1 Poses como item de metaprogressão (ideia do usuário, NÃO implementado)

A pose de vitória é o encaixe natural pra uma **quarta moeda cosmética**, ao
lado de emote / variante de ultimate / variante de hino (seção 9.4 e 17): cada
herói pode ter várias poses, destravadas por vitória ou compradas, escolhidas no
loadout do mesmo jeito que o hino já é. A infra praticamente já existe — a
chave `"victory"` em `HERO_AVATAR_ART` viraria uma LISTA, exatamente como
`HeroAnthems` fez com as tomadas de hino, e o `VictoryHeroStage` leria o índice
escolhido em vez de uma chave fixa.

O que torna isso interessante não é ter mais um boneco dançando: é que a pose
pode **encostar no perdedor**. Duas direções que o usuário levantou, as duas
provocação de verdade em vez de enfeite:

- **Bater no que sobrou da vida dele.** O campeão atravessa a tela até o número
  de vida do derrotado e fica atacando ele, com a animação de attack. Reaproveita
  a caminhada que a cena já faz (é a mesma marcha, com outro destino) e o
  spritesheet de attack, que todo herói já tem.
- **Dançar em cima da dock dele.** Em vez de parar no meio do painel, o campeão
  sobe no dock do perdedor e comemora ali — em cima das ferramentas que o outro
  usou a partida inteira.

Ambas dependem de a cena de vitória saber ONDE estão os elementos da HUD do
perdedor, o que hoje ela não sabe (o `VictoryHeroStage` só se ancora no painel).
Nada difícil: seria passar a posição de tela do alvo e trocar o destino da
caminhada — a mecânica de "andar até um ponto e trocar de animação ao chegar" já
está pronta e é a mesma dos três casos.

**Uma nota de escopo pra quem for pegar isto:** hoje o dock do perdedor e a
vida dele nem sempre estão na tela do jeito que a ideia supõe — desde
2026-09-04 a HUD mostra só o lado LOCAL, e ouro/vida do adversário moram na
placa do herói no tabuleiro, não num dock. A versão "dançar na dock dele" só faz
sentido literal pra quem PERDEU (é a dock dele que está na tela); pra quem
ganhou, o alvo equivalente é a placa do herói derrotado.

## 19. A PORRADA — a grid manda no combate (2026-09-14)

A torre não escolhe só a metade do campo: ela escolhe **uma das 4 faixas**
(§12 e `docs/notas/troops__march_band.md`), e a partir daqui a faixa é
**trilho**. A leva nasce nela, marcha nela e morre nela.

### 19.1 A regra base (implementada)

- O combate normal entre tropas só engaja unidades do **mesmo grid**. Melees
  começam a se alinhar com inimigos do próprio grid até 2 grids de distância
  horizontal; o ataque normal só mira, anima e causa dano dentro do alcance
  real de golpe (0,78). Grids norte e sul nunca entram em combate corpo a corpo
  entre si. Habilidades explicitamente cruzadas, como o disparo de apoio do
  Vigia Cruzado e o Ricochete (§19.5), continuam sendo exceções próprias.
- **Uma vaga por inimigo.** A primeira que chega ocupa o 1x1.
- A aliada que vem atrás **não entra na mesma luta**: passa reto, dentro da
  própria faixa, sem atacar e sem ser atacada enquanto atravessa.
- Terminada a luta, se ainda houver inimigo livre na mesma faixa, ela volta a
  engajar normalmente.
- **Alcance continua atirando de trás** — a vaga é da porrada, não do tiro.

Por que isso vale a partida: escolher a fileira no clique da torre passa a ser
uma leitura de rota (quem cruza com quem, quem passa reto pro núcleo), e não um
detalhe de desenho.

### 19.2 A ELITE é a exceção — sem flanco genérico (implementado)

Se todo mundo anda no trilho, a elite (`melee_especial`) ainda pode sair do
trilho quando a vaga direta está ocupada, mas não existe mais uma manobra
automática de arco nem congelamento do alvo. O posicionamento é determinístico:

- ela pode procurar espaço na faixa vizinha pelo desvio normal;
- a `DOBRA-BRIGA`, quando entra como segunda unidade da mesma luta, calcula um
  ponto lateral livre do inimigo e caminha até ele; se os dois lados não
  couberem, fica atrás do inimigo no eixo da marcha;
- o combate vale pela **altura de agora**, não pela de nascimento.

A decisão de espaço da `DOBRA-BRIGA` é reavaliada a cada 0,2 s; entre essas
leituras só há um passo de movimento, evitando varredura de tropas por quadro.

### 19.3 Elite — cinco arquétipos (implementado em 2026-09-14)

As cinco ficaram boas demais pra morrer na conversa. Cada uma é um **elite
diferente por herói**, não um empilhamento de regras na mesma tropa:

- **Rouba o posto.** Chega no 1x1 e troca de lugar com a porrada base, que
  volta a marchar. O elite vira relevo de linha de frente: quem estava gasto
  sai da briga vivo.
- **Dobra a briga (2x1).** A única que pode entrar numa luta já ocupada. Não
  cria vaga nova pra ninguém — é privilégio dela, e transforma um 1x1 perdido
  em vitória rápida.
- ~~**Assassina.**~~ REMOVIDA em 2026-09-24: ignorar tropa virava passe
  livre pros DOIS lados — a porrada rival trocava um golpe de passagem e
  seguia pro núcleo também, e a luta virava corrida.

Leitura: Gume é a **execução**, Sombra a **infiltradora**, Rouba-Posto o
**revezamento de linha**, e Dobra-Briga a **pressão 2x1**.

### 19.4 O ALCANCE é guarda-costas (implementado)

O entupimento do alcance não se resolve com regra de fila: se resolve dando um
**dono** pra cada atirador. Cada tropa de alcance adota **um** melee da própria
faixa e marcha colada nele, uma distância atrás:

- o melee avançou (venceu a briga, ganhou terreno) → **o atirador avança
  junto**, mesmo que já tivesse inimigo no alcance dele. Ninguém fica sozinho
  lá na frente.
- o melee está logo à frente → o atirador **segura** a uma distância de
  escolta, em posição de tiro, em vez de entrar na briga.
- o melee ficou **atrás** dele (o da faixa morreu e o próximo nasceu lá na
  base) → o atirador **não espera**: marcha. Atirador parado é comida de
  torre, e essa espera foi o primeiro bug da escolta em campo.
- o melee morreu → adota outro da faixa. Sem melee na faixa, marcha normal.

O par é por **ordem de marcha** (o atirador mais avançado guarda o melee mais
avançado), então dois atiradores nunca caem no mesmo ponto: eles se espalham
pela coluna sozinhos. Sobrando atirador, ele entra na fila atrás, mais um passo
recuado.

Números em `res://tuning/troop_escort_tuning.tres`.

### 19.5 Distância e Especial — fogo cruzado e presença de campo (implementado)

As variantes agora usam a divisão norte/sul como parte da identidade da tropa:

Desde 2026-09-18 **toda** tropa do slot Distância atira de 4 grids — o alcance
que era da variante Atoleiro virou a raiz do arquétipo (`TroopReach.
RANGED_SLOT_RANGE`). As variantes do slot não disputam mais distância: elas
disputam cadência, pancada e apoio.

- **Certeiro** tem dano +60%, cadência mais lenta e mira a maior ameaça
  disponível.
- **Cobertura** intercala os disparos: um no inimigo, o seguinte no aliado mais
  à frente da própria faixa, que ganha uma carga de escudo (absorve um golpe
  inteiro, teto de 2 cargas). Metade do DPS em troca de blindar a linha de
  frente. Substituiu o Atoleiro.
- **Vigia Cruzado** mantém sua marcha e, em cooldown próprio, dispara na faixa
  oposta. O acerto causa dano reduzido e acelera temporariamente os aliados
  daquela faixa.
- **Ricochete** faz o projétil saltar para um inimigo da faixa oposta depois do
  primeiro impacto.
- **Avanço** incorporou a Cisão: ao morrer, gera os dois corpos menores.
- **Eco de Guerra** cria um holograma piscante na outra faixa, que executa um
  ataque reduzido e desaparece.
- **Falange** (era variante do Porrada, onde era redundante com a Muralha) é a
  amarra da lane: enquanto a especial vive, ela engole 30% de todo golpe que os
  aliados **daquela lane** levam, onde quer que eles estejam — a vida alta do
  bloqueador vira o pool de vida da lane. Um elo pisca da vítima até ela a cada
  golpe engolido. Matar a falange derruba a lane inteira de uma vez.
  Substituiu o Portalante, removido do jogo.

Com isso a **build tank** fecha em três peças: Porrada *Muralha* + Especial
*Falange* + Distância *Cobertura*. E o Porrada ganhou **Gêmeos** na vaga que a
Falange deixou: a leva inteira nasce em dobro, cada corpo com metade da vida —
o único eixo de quantidade do jogo.

## 20. O ULTIMATE virou a entrada do herói — e os golpes antigos viram LOJA (2026-09-18)

### O problema

O ULTIMATE nasceu em 2026-08-31 como **defesa**: o herói pousava na lane mais
ameaçada e limpava a ameaça que ia estourar o núcleo. Fazia sentido na
gameplay daquela época — a fase de combate durava **7 segundos** e depois
vinha uma leva nova, então limpar custava ao adversário 7 segundos.

Em 2026-09-16 a fase de combate passou a durar **até a última tropa morrer ou
pontuar**. A partir daí limpar a faixa não custava 7 segundos: custava a
**virada inteira**, que recomeçava do zero. O relato:

> "O nosso botão de ultimate foi criado pra ser uma defesa contra a gameplay
> que tínhamos antes. Porém agora virou um botão muito forte e muito SAFE, e
> está fazendo com que o jogo se prolongue quando era pra ter terminado.
> Estou pensando em remover ele! Mas eu não queria perder o efeito do card, da
> música, do efeito visual."

### O que ele virou

**O herói entra de verdade no campo e vira mais uma tropa.**

1. Clicar no ULTIMATE **dispara na hora**, como sempre. Ele entra na faixa de
   marcha com **mais tropas inimigas**.
   *(Houve uma tarde em que o jogador escolhia a faixa e confirmava num OK.
   Foi tirado no mesmo dia: "tá muito complicado isso de escolher lane e ter
   que confirmar". O recorte por faixa ficou; a etapa de escolha saiu.)*
2. A apresentação roda igual — card, música, holofote — mas **contida naquela
   faixa**, não na tela inteira. **Nenhum golpe**: ele só chega.
3. Quando a cena baixa, **o herói fica**: vira uma unidade de combate de
   verdade, a PORRADA do próprio exército no **nível 4**.
4. Ele **briga junto com a tropa**, ocupa **uma vaga de briga** (o resto da
   linha passa ao lado), pode **morrer**, e pode **pontuar no núcleo**.
5. Quando a virada fecha, ele sai de campo e volta pra base.

O nerf não veio de número novo: veio de ele passar a obedecer a regra da vaga
de briga, que o jogo já tinha. E a virada volta a fechar, porque ninguém mais
é apagado do campo.

### A FILA — o ultimate como resposta

Se o adversário clicar no ULTIMATE **durante a apresentação** do primeiro, o
dele entra na **fila** e sobe assim que a cena do primeiro baixar. Um card de
cada vez.

Só vale clicando **durante** o show — depois disso é um ultimate solo comum.
É essa janela curta que transforma o segundo golpe numa **resposta** em vez de
uma coincidência, e é o que pode acabar em **duelo de heróis no meio da
faixa**, se os dois escolherem a mesma.

Quem responde chega inteiro e escolhe onde cair sabendo onde o outro está.
Essa vantagem é de propósito: faz pensar duas vezes antes de ultar cedo.

### LOJA — os golpes antigos ficam guardados

**Os ultimates antigos não foram apagados.** As receitas continuam todas em
`scripts/heroes/ultimates/` (Meteoro do Zarak, Bomba Ácida da Lumali, o fecho
virado-pra-trás do Gorlas, o Caixão da Velara...), registradas em
`scripts/data/hero_ultimates.gd`, e o loadout de ultimate da tela de herói
continua funcionando.

O que mudou é que o **efeito** delas está desligado por uma chave:
`tuning/hero_lane_unit_tuning.tres` → **`legacy_strikes_enabled`** (false).
Ligar devolve o golpe antigo **por cima** da entrada nova.

**O plano é esse virar item de LOJA.** O jogador compra o golpe e ele passa a
acontecer no pouso, antes de o herói começar a brigar — a entrada em campo
continua sendo a base de todo mundo, e o golpe é o que se compra. Isso
resolve os dois lados: o ultimate deixa de ser SAFE pra quem não comprou, e o
espetáculo que já está pronto e pago não é jogado fora.

O que falta pra isso existir:
- a chave sair do `.tres` global e virar **por jogador e por golpe** (o
  loadout já sabe QUAL golpe; falta saber se ele foi COMPRADO);
- entrar na metaprogressão junto com as outras moedas (ver a seção de
  progressão e `Progression.ultimate_unlocked`, que já faz desbloqueio por
  vitórias — a loja seria a segunda porta pro mesmo item);
- decidir se o golpe comprado é **mais fraco** que o de antes, já que agora
  ele soma com um herói que fica em campo. Quase certamente sim.
