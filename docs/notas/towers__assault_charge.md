# assault_charge.gd + assault_charge_fx.gd — o ATAQUE CARREGADO

<a id="cabecalho"></a>
## cabecalho

2026-09-29. Ele achou a partida "frenética" contra a IA: dava pra fazer tudo, mas com
atenção demais. O ataque à torre era o maior culpado: o dano vinha picado em golpes e o
primeiro caía logo depois do aviso, então DEFENDER era reflexo ("quase sempre eu levo o
primeiro hit"). Troca de regra combinada: o herói CARREGA e solta UMA pancada no fim;
escudo dado a qualquer momento antes dela salva tudo. Defender vira decisão ("ele tem 2
de mana?"), não reflexo.

A animação é dele (o mesmo encadeamento da pose de obra com martelo): 3 etapas.
1. ERGUER: do idle, ergue a arma (toca 1x).
2. SEGURAR: lá em cima, energizando (laço até a hora da pancada).
3. PANCADA: do último quadro da 2, a pancada (toca 1x).

Hoje é TAPA-BURACO com a folha `attack` que cada herói já tem: quadros até o de segurar
= erguer; o de segurar parado = laço (tremor + halo + brasas por código); o resto =
pancada. Quando a arte do PixelLab chegar (3 folhas, só o LADO), é trocar a fonte do
quadro em `pose()` e no `render_heroes.gd` — o relógio e a regra não mudam.

Chave: `tuning/tower_assault_tuning.tres` → grupo "Carregar (09-29)", `charge_enabled`
(false devolve os golpes picados). Backup: `../backups/ataque-carregado-2026-09-29/`.
Não conferido rodando.

<a id="linha-do-tempo"></a>
## linha do tempo

Contada da CHEGADA do herói ao lado da torre (o pré-aviso e a caminhada vêm antes).
- `hold_at` = quadro de segurar / 12 fps (Gorlas: quadro 4 → 0,33 s erguendo).
- contato em `attack_seconds` (**4,5 s desde 2026-10-03**, era 6; ver #carga-4-5). A pancada começa um tico antes, pra o quadro do
  contato (`ImpactFrames`, Gorlas 7º) cair exatamente nele.
- `ends_at` = fim da volta da pancada (~0,3 s depois).
Quadro de segurar: `charge_hold_frames` por herói; sem entrada = 2 antes do contato
(Gorlas/Velara/Zarak/Lumali: quadro 4; Vossan: 2). O herói encara a torre: lado, sul
ou norte (09-29, pedido dele) — a folha de ataque tem as três fileiras, mesmo quadro.

<a id="pancada"></a>
## pancada

`TowerAssault._tick_charge` (host): no contato, `attack_damage` inteiro de uma vez pelo
`TowerHealth.damage` (com escudo ele devolve sem tirar nada), som do impacto e
`charge_hit_bursts` faíscas (3) — todas pelo `HeroUltimateFx.spawn`, que grava pro cliente.
`hitting()` vale da chegada até o contato: é o que a IA lê pra erguer o escudo
(`ai_tower_shield.gd`, `ai_shield_delay` depois de ver o herói carregando).

<a id="escudo"></a>
## escudo

`charge_shield_holds`: escudo de pé na torre atacada NÃO acaba antes da pancada — ele
dura até ela quicar (+0,25 s). Enquanto o herói ainda vem (aviso/caminho) o escudo não
cai abaixo de 1 s. Sem isto, escudo dado no grito (9 s) às vezes acabava um instante
antes do contato (aviso + caminho + 6 s) e a regra "escudo salva tudo" mentia.
`TowerHealth.hold_shield` só estende escudo que já existe. O cliente vê pela `t_sh`.

<a id="brilho"></a>
## brilho

`assault_charge_fx.gd`, chamado pelo `render_heroes.gd` só com carga ativa:
- halo (`FX/light_falloff_soft.png`) atrás do herói, na cor do herói (`charge_colors`),
  cresce até `charge_glow_size` e pulsa de 1,5 a 7 vezes por segundo — acelera até a pancada;
- tinta quente no sprite no ritmo do pulso; tremor de até `charge_shake_px` (pixel inteiro);
- `charge_embers` brasas subindo em volta, só segurando.
Custo: 1 textura + ~7 retângulos por herói carregando; nada roda sem ataque.
Cliente online: a pose sai de `started` (retrato `asl_`), mesmo relógio do host.

<a id="camada"></a>
## camada (2026-09-29, "tira esse color rect azul")

No jogo o halo saiu como um QUADRADO AZUL em volta do Gorlas: o herói é desenhado na
camada do time (`hero_outline_layer.gd`), que tem o shader de CONTORNO na cor do time
(`shaders/hero_outline.gdshader`) — tudo desenhado ali ganha contorno, e o halo inteiro
virou um bloco azul. Agora:
- `render_heroes.gd` só anota onde o herói carregando está (`charge_fx[team]`: centro já
  com tremor, tamanho, pose) e pinta a tinta quente no sprite;
- `scripts/rendering/assault_charge_layer.gd`, duas instâncias na `HeroLayer`, SEM material:
  a de trás (aura) nasce antes dos heróis e a da frente (partículas) depois deles. Redesenham
  junto com os heróis (`queue_redraw_heroes`). A de trás lê a anotação do quadro anterior (um
  quadro de atraso na aura, não se vê).
- A aura é um `GradientTexture2D` radial feito 1x em código (`glow_texture`): a PNG de luz
  tinha a cor pré-multiplicada e sujava a borda de preto.
Não é nó de Particles: é desenho (7 quadradinhos + 1 textura por herói carregando), mesmo
visual do GIF que ele aprovou, e sai igual no cliente online.

<a id="quadros-por-folha"></a>
## quadros por folha e por direção (2026-09-29, Velara)

O quadro de SEGURAR e o do CONTATO mudam por direção e por FOLHA, então moram na tabela de
arte (`HERO_AVATAR_ART[herói].charge_frames = {down/up/side: [segurar, contato]}`), lida por
`HeroAvatarArt.charge_frames`. Skin troca a tabela inteira e não tem a chave → conta
automática (2 antes do contato do `ImpactFrames`). `charge_hold_frames` no .tres ainda vale
por cima (número ou {down/up/side: n}). O tempo da carga é calculado com a direção
(`TowerAssault._charge_attack`, host e cliente, a mesma conta do desenho).

Velara (pedido dele, folha `vampire_attack.png` refeita, antiga no backup
`../backups/aura-sem-shader-2026-09-29/`):
- SUL = "combat_cape_claw_west" sul do PixelLab (4168862b) — segura no 3 (braços abertos),
  contato no 5 (o anel da capa);
- NORTE = a de antes (v2) — segura no 3 (asas abertas), contato no 5 (anel vermelho);
- LADO = a de antes INVERTIDA ("tá ao contrário, o último quadro é o de carregar") — começa
  agachada com a garra acesa (segura no 0, sem erguer), contato no 3 (o talho na frente).
A inversão vale pro ataque inteiro (ULT em campo, mexer o caldeirão). O `ImpactFrames`
da Velara (7) ficou como estava: as skins usam ele.

Zarak (09-29, folha de sempre, sem trocar arte): SUL segura no 3 (chama do cajado no máximo)
e acerta no 5 (arco de fogo); NORTE segura no 2 (chama erguida) e acerta no 4 (arco varrendo);
LADO segura no 4 (braço estendido) e acerta no 6 (anel de fogo). Backup da tabela:
`../backups/carga-zarak-2026-09-29/`. Prévia: script em Python da sessão (mesma conta do jogo).

<a id="hit-stop"></a>
## hit stop (2026-09-29)

Ele: "ataque tá xoxo, sem graça... hit stop sem parar o tempo". No contato o herói fica
CONGELADO no quadro da pancada `charge_hit_stop` (0,5 s) tremendo 2 px; o jogo segue. Mora na
linha do tempo (`tl.stop`, `ends_at` + stop) — host e cliente veem igual, e a guarda do defensor
dura junto. Torre: estouro branco 0,08 s e vermelho forte (`hit_flash_seconds` 0,5, tremor 0,4 s/5 px).
Backup: `../backups/hit-stop-2026-09-29/`. Não conferido rodando.

<a id="onda"></a>
## onda — ataque à distância (2026-09-29)

Ele: o herói bate de LONGE (casa da lane, a do meio fica pro defensor) — "Gorlas bate o martelo no
chão e faz uma onda que vai até a torre". A posição NÃO mudou (`_vertical_stand`); só o golpe:
o martelo bate `charge_wave_seconds` (0,3 s) antes, o hit stop congela ELE ali, e a onda corre até
a torre; dano, tremor e flash da torre chegam com ela em `impact_at` (hora da defesa intacta).
`timeline.slam_at`, `wave_t`, `TowerAssault.wave_of`, desenho `AssaultChargeFx.draw_wave` (anel no
chão, rachadura, pedrinhas, frente achatada na cor do herói) na camada de trás. Mesma onda pra
todos por enquanto. 0 s = pancada direta. Não conferido rodando.

<a id="folhas-proprias"></a>
## folhas próprias — erguer / segurar / soltar (2026-09-29, Revoada da Velara)

Herói com `charge_intro` + `charge_hold` + `charge_release` na `HERO_AVATAR_ART` usa as 3 folhas
(`AssaultCharge._sheet_pose`): erguer toca 1x, segurar em laço (quadro 0 = referência, fora do
laço), soltar 1x e CONGELA em `charge_release_contact` no hit stop. Mesma hora de impacto; sem as
3 chaves volta a folha "attack". Folhas: 3 fileiras (baixo, cima, lado = cópia do baixo — ataque
lateral dormente). PixelLab: v3, 48px, encadeado (segurar/soltar partem do último quadro do
erguer). Velara: `vampire_revoada_{intro,hold,release}.png`, contato 4. O segurar de frente saiu
fraco (quase parado) — candidato a refazer. `charge_hit_stop` subiu pra 1,0 s ("tem que ser ÉPICO").
Folha nova carrega sob demanda (LazyArt), como as outras do herói — sem pré-carga ainda.
Projétil em pixel art (mesma noite): "charge_projectile" na HERO_AVATAR_ART (folha horizontal de
quadros quadrados) substitui a onda desenhada — Velara: enxame de morcegos 48px, 4 quadros
(`vampire_revoada_proj.png`), `projectile_fps`/`projectile_scale` no tuning. O segurar da Revoada
foi refeito ("não tá imponente"): asas batendo maior, cabelo voando; de costas, redemoinho de
morcegos. v1 em `../backups/revoada-2026-09-29/vampire_revoada_hold_v1.png`.

<a id="tres-ataques"></a>
## Terremoto, Corrente em brasa, Bolhão (2026-09-29, noite)

Mesmo padrão da Revoada: erguer 9 (8 + referência), segurar 9 em laço, soltar 7, contato 4,
frente/costas (lado = cópia da frente). Montadas pelo spritesheet do PixelLab (`/spritesheet`,
células centradas no pivô) alinhadas contra o idle do herói. Projéteis pixen 48px + animate 4
quadros: pedras (Gorlas), corrente em brasa (Zarak, gira pro alvo: `charge_projectile_angle`),
bolha (Lumali, escala 1,0 (todos)). Um quadro do soltar do Zarak (frente) veio
marrom — trocado pelo vizinho. SOM: AudioManager "ATAQUE TORRES/<Herói>/Disparo|Hit|Defesa"
(`play_tower_attack`), sons provisórios pelo nome; Disparo no martelo, Hit na torre, Defesa na
rebatida.

<a id="carga-4-5"></a>
## carga 4,5 s — 2026-10-03

Pedido dele: a janela pra punir quem medita (SEM DEFESA) ficava ~3-3,5 s; "e se a gente diminui
1,5 s do carregamento do ataque?" → `attack_seconds` 6 → 4,5 no .tres. Ganha +1,5 s de janela
SEM DEFESA. Nada foi refeito: corte de DEFESA (1,5 s antes), trava de 1 s, investida, IA, prévia
na barra, SEM DEFESA, online e o "segurar" da animação saem todos de `impact_at`. Vale pra todo
ATAQUE e SABOTAR: quem defende passa de ~6,5 s pra ~5 s pra apertar contando do balão (ainda
acima dos "4,5 s pra apertar" de 09-29, ver towers__tower_guard.md#dbz). Voltar = apagar a linha
`attack_seconds` do tower_assault_tuning.tres. Backup `../backups/carga-4-5-2026-10-03/`.
