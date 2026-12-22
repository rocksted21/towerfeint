# Ajuste central das partículas

<a id="cabecalho"></a>
## `cabecalho`

`tuning/particle_effects_tuning.tres` reúne os emissores `CPUParticles2D` e
`GPUParticles2D` encontrados nas cenas. O mesmo arquivo controla a redução
automática quando o FPS cai e o botão geral da tela Opções → DEBUG.

### Amount por emissor

Cada chave tem o formato `res://cena.tscn::Caminho/Do/Node`. Para o próprio nó
raiz da cena, o caminho é `.`. Os valores iniciais reproduzem o `amount` que a
cena usa hoje. Um valor positivo substitui esse amount, `0` desliga somente
aquele emissor e `-1` volta a herdar o valor definido na cena. Cenas adicionadas
depois podem ser incluídas no dicionário seguindo o mesmo formato.

O controlador registra também emissores criados durante a partida, inclusive
projéteis e efeitos instanciados por código. A qualidade reduzida multiplica o
amount por `reduced_amount_multiplier`; o nível mínimo pausa partículas sem
alterar a simulação de tropas, ataques ou rede. Efeitos `one_shot` interrompidos
não são reproduzidos de novo quando o jogador liga as partículas.

### Controle geral

Em qualquer build: Opções → VISUAL → PARTÍCULAS. A preferência é salva em
`user://particle_fx_settings.cfg`. Desligar pausa e oculta os emissores CPU/GPU;
ligar restaura os emissores contínuos. A chave não aparece no jogo exportado,
que continua usando `particles_enabled_by_default`.

### Qualidade adaptativa

`adaptive_quality_enabled` habilita a amostragem de FPS. Depois de
`bad_samples_to_drop` amostras abaixo de `drop_fps`, a qualidade cai um nível;
`good_samples_to_recover` amostras acima de `recover_fps` recuperam um nível.
Isso altera somente a apresentação visual. Os limiares podem ser ajustados no
grupo “8. Partículas e desempenho” do `TuningHub.tscn`.
