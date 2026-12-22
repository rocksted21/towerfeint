# MINA DE OURO — torre de renda (2026-10-02)

<a id="cabecalho"></a>

─── DE ONDE VEIO ───
Na conversa da "vantagem sobre o outro" ele lembrou do Bloons ("construção que dá dinheiro,
evolui... isso sim é um game change") e fechou: "uma construção que não ataca e gera renda
passiva, 10 a cada virada... igual pra todos os heróis". O +OURO (herói minerando) é outra
peça (ver heroes__base__hero_home_task.md).

─── A REGRA ───
- 5ª opção do anel de CONSTRUIR (`BoardRingOptions.build_slots`), embaixo (`mine_angle` 90).
- Arquétipo `"mina"` em `game.tower_archetypes`, igual pra todos os heróis. 1 coluna × 2
  fileiras (como a base). NÃO atira (`TowerCombat._update_tower_attacks`), NÃO solta tropa
  (`TowerReinforcements`), NÃO tem alcance (`TowerRangeShape.rect_for` vazio).
- Paga o dono TODA VIRADA junto da renda (`MatchSetup._deposit_turn_income` →
  `GoldMine.pay_turn`), mais por nível: "+N" pulando dela + o selo no ouro do dono.
- Evolui (EVOLUIR de sempre), vende, e é alvo do ATAQUE como qualquer torre. O custo de
  verdade é a CASA ocupada (uma torre a menos defendendo e mandando tropa).
- Conta como "torre construída" pro +MANA (dá pra bater nela).

<a id="numeros"></a>
─── NÚMEROS (economy_tuning.tres, grupo "MINA DE OURO") ───
Constrói 40; evolui 40 / 50. Paga 10 / 20 / 30 por virada (nv1 se paga em 4 viradas; renda
base é 15, 20 depois da virada 10). `mine_enabled` desliga tudo (some do anel).

<a id="ia"></a>
─── IA ───
`LiveOrders._try_red` → `GoldMine.ai_order`: depois de `mine_ai_min_towers` torres, uma mina a
cada `mine_ai_towers_per_mine` torres, com `mine_ai_chance` por vez que pensa e ouro pro preço
(+ `mine_ai_reserve`). Lugar: o primeiro livre da zona dela (`_find_ai_tower_anchor`).

─── ARTE ───
PROVISÓRIA (o PixelLab sem geração até 10-04): montada do pacote de tesouro do CraftPix
(`tilesets/treasure-32x32-objects-and-icons-pixel-pack/PNG_n_tiled/Objects.png`) em
`scenes/torres/mina/mina_nv1..3.png` — nv1 montinho e barra, nv2 montes e barras, nv3 o baú
dourado com ouro na frente. Cena `scenes/torres/Torre_Mina.tscn` (Nivel1..3 + sombra), a
mesma pra todo herói (`TowerScenes._path_for`). Ícone do anel: a moeda.

─── ESTADO ───
Entregue SEM rodar. Backup `../backups/mina-anel-2026-10-02/`.

## IA com orçamento e retorno — 2026-10-02

Para os cinco heróis, `HeroAiEconomy` substitui o sorteio de `ai_order`
anterior à estratégia. Constrói após o mínimo militar; uma mina inicial,
depois limite proporcional às torres militares. Evolui pelo acréscimo de
renda e só se esse acréscimo recupera o preço antes do limite da partida,
com uma virada de margem. Não investe sob defesa urgente ou ataque visível;
prefere posição recuada, sem trocar a cobertura de uma lane ameaçada por renda.

`HeroAiBoard` separa minas das fontes militares; mina não conta como defesa,
objetivo da build, nem leva do Zarak. A consulta de níveis de reforço retorna
`[]` para mina, e o Chamado não a seleciona. Custos/renda e mecânica de
pagamento continuam os configurados em `EconomyTuning`.
