# Skills por nível — 2026-10-01

Aprovado pelo jogador. Nível máximo 4. O degrau fica fixado no início da
skill (`hero_skill_level`); a lane escolhida viaja em `hero_skill_band`.
Os números ficam em `tuning/hero_skill_progression.tres`.

| Herói | Nv1 | Nv2 | Nv3 | Nv4 |
| --- | --- | --- | --- | --- |
| Velara | Encanta comum nv1 | Comum até nv2 | Comum até nv3 | Inclui especial |
| Zarak | Uma tropa até nv1 | Uma até nv2 | Uma até nv3 | Leva inteira da torre; especial liberada |
| Gorlas | Buff comum nv1 | Comum até nv2 | Comum até nv3 | Inclui especial; raio 3 → 4 células |
| Lumali | Slime nv1 → nv2, 75% HP | Também nv2 → nv3, 75% HP | Também cura nv3 para 100% | Inclui especial; todo retorno com 100% HP |
| Vossan | Bênção comum nv1, revive 50% HP | Comum até nv2, 50% | Comum até nv3, 50% | Inclui especial; revive 75% HP |
| Aldran (ESCUDO, 10-03) | Uma nv1 | Uma nv2 + uma nv1 | Uma nv3 + uma nv2 + uma nv1 | Uma nv3 + uma nv2 + duas nv1 |
| Natureza (CASCA, 10-02) | Casca em comum nv1 | Comum até nv2 | Comum até nv3 | Inclui especial |

- Gorlas mantém aceleração 1,35 e redução de dano de 20% em todos os níveis.
- Nenhuma fusão cria nível 4. O Mártir continua com uma ressurreição por corpo.
- Zarak filtra a leva real da torre antes de selecionar a maior tropa permitida.
  Uma base nv3 tem nv1/2/3 e pode fornecer a permitida. Alcance nv3 só fornece
  nv3; não é candidata antes de herói nv3. Até nv3 nasce uma tropa, inclusive
  na variante Gêmeos. No nv4 entram todos os corpos da leva e a variante.
- A leva de skill não consome bônus guardados de JUNTAR/FeintHardening. Mantém
  os limites de especial viva do sistema de reforços. ALCANCE nv4 continua
  soltando sua leva nas duas lanes, conforme o spawn normal da torre.
- Cada skill escolhe o alvo na lane tocada. Zarak escolhe uma torre que alimenta
  essa lane. O Tambor acompanha a tropa dessa lane e beneficia as elegíveis
  dentro do círculo, inclusive aliadas próximas na outra lane.
- IA existente e botão legado podem chamar `use(team)` sem lane: seleção
  automática continua disponível e obedece os mesmos níveis. Novas IAs por
  herói ficaram para depois, conforme pedido do jogador.

## Visibilidade e online

Carta de skill: mesmo selo do nível do herói + alcance/benefício curto.
Tocar a carta abre a escolha de lane na cor da skill e mostra sua regra atual,
com texto 18. LEVEL UP anuncia o novo desbloqueio, com destaque no nv4.
Host valida nível/lane e cobra mana só se o módulo aceitar o uso. Cliente envia
`band`; os carimbos escalares e `martyr_hp_ratio` seguem no snapshot genérico.
O revive guarda a porcentagem da bênção, mesmo que o herói suba depois.

## Lumali: alvo perdido

A morte ou invalidação do alvo limpa o vínculo antigo. Busca outra slime na
lane escolhida, respeitando o nível da skill. Procura a cada 0,5 s e espera
até 3 s por um alvo elegível; o limite total de 45 s não reinicia. Se o alvo
morrer ainda na descida, o trajeto parte da posição atual e muda de destino,
sem teleporte. A existência no campo é conferida a cada 0,5 s e na chegada,
sem manter referências a corpos removidos como alvos válidos.

## Curva de XP

Só viradas: +3 por virada passada; a primeira começa com 0. Custos 12/15/18,
acumulados 12/27/45: nv2 no turno 5, nv3 no 10, nv4 no 16. Ataques e abates
não dão XP. `turns_only` ignora ganhos antigos e impede ganhos individuais.

## Escopo da conferência

Não foi solicitado teste de partida. Compilação estática é feita em cópia
isolada; desempenho no aparelho e online em duas máquinas dependem de jogo real.

Compilação final: 20 scripts recompilados com autoloads, 0 erros.
Registro em `work/skills-por-nivel-2026-10-01/compilacao.log`.
Nenhuma partida, APK ou teste em duas máquinas foi executado nesta tarefa.

## Ajuste após jogar — 2026-10-01

Escolha manual da SKILL dormente (`skill_lane_pick_enabled=false`): habilidade
volta a sair com um toque e seleção automática do herói. Removidos nível
e ATÉ1/2/3 da carta, que volta a nome/ícone/mana. A progressão das skills
e os avisos de LEVEL UP seguem ativos. CHAMADO da IA sem teto de usos
por turno (`ai_call_max_per_turn=0`); ULT já ilimitado por mana.
ULT mantém a escolha de lane (`lane_pick_enabled=true`); desligá-la junto
com a skill foi corrigido após esclarecimento do jogador.
