# Notas de `scripts/shop/crystal_shop.gd` e `crystal_shop_tuning.gd`

<a id="cabecalho"></a>
## `cabecalho` (2026-09-25)

Pedido dele: "bora ganhar dinheiro — vender por grana, real dollar". Decisão
da conversa: vender **pacotes de CRISTAIS** (a moeda que a janela SKINS já
cobra e que já cai por partida), não skin por skin. Motivo: a loja inteira já
é em cristais; vender pacote é 3-4 produtos no Play Console e nenhuma página
de SKINS muda.

- Plugin: **GodotGooglePlayBilling 3.3.0** (oficial, godot-sdk-integrations,
  Billing Library 9.1.0) em `addons/GodotGooglePlayBilling/`, ligado em
  `project.godot` [editor_plugins]. Precisa de gradle build — o
  `build_aab.sh` já liga, e desde 2026-09-25 também GARANTE a linha do plugin
  no project.godot do clone (o editor aberto pode regravar o arquivo sem ela).
- Mora dentro do autoload Progression (`Progression.shop`), criado no
  `_ready` dele — sem autoload novo no project.godot pelo mesmo motivo.
- Sem o singleton `GodotGooglePlayBilling` (PC, web, APK instalado fora da
  Play) a loja não existe: `available()` = false e o botão de preço mostra
  "SÓ NA PLAY".

<a id="tuning"></a>
## `tuning` — `tuning/crystal_shop_tuning.tres`

- `product_ids` = ids dos produtos no Play Console (produto no app,
  **consumível**): `cristais_p`, `cristais_m`, `cristais_g`, `cristais_gg`
  (P/M/G/GG — neutros de propósito: dá pra mudar a quantidade sem o id mentir).
  O Google não deixa reaproveitar id apagado.
- `crystal_amounts` = 500 / 1100 / 2400 / 6500 (bônus 0/10/20/30% sobre o
  menor). `badges` = o selo de cada cartão.
- O PREÇO não mora aqui: é o do Play Console, e o texto vem pronto do Google
  na moeda do jogador (`formatted_price`). Sugestão de preço base: R$ 4,99 /
  9,99 / 19,99 / 49,99 (skin de herói = 900 cristais ≈ R$ 9).
- `fake_in_editor`: rodando pelo EDITOR a loja finge a Play (preço de
  mentira, compra entra na hora com token `fake:...`). Export nunca finge.
  Cuidado: o editor fica logado na conta GM de verdade, então cristal fingido
  vai pra nuvem dessa conta.

<a id="handle"></a>
## `handle` — o caminho de uma compra

1. `buy(id)`: exige conta registrada (`Account.is_registered()`); sem conta a
   tela abre a porta de conta, igual à ranqueada. Manda o id da conta
   embaralhado (`sha256`) pro Google (`set_obfuscated_account_id`, antifraude).
2. `on_purchase_updated` / `query_purchases_response` -> `_handle`:
   - PENDING (boleto/Pix): marca pendente, NÃO credita.
   - PURCHASED: sem conta -> deixa na Play (volta no próximo
     `query_purchases`, que roda ao conectar, ao entrar na conta e ao voltar
     do segundo plano). Com conta -> `Progression.credit_purchase(token)` e
     depois `consume_purchase(token)` (consumir já reconhece; sem isso o
     Google devolve o dinheiro em 3 dias).
   - Compra que não é pacote desta loja nunca é consumida.
3. Consumo que falhou volta no próximo `query_purchases`; o crédito não
   repete porque o token já está no save.

<a id="credito"></a>
## `credito` — `Progression.credit_purchase`

`ProgressionStore.crystal_purchases` guarda token -> cristais. O token entra
uma vez só; o saldo (`tower_skin_shards`) sobe junto. Na nuvem, a junção por
token garante que compra paga nunca some quando dois aparelhos brigam — ver
`docs/notas/progression__progression_cloud.md#compras`.

<a id="falta"></a>
## O que falta (fora do código)

- Perfil para pagamentos (conta de comerciante) no Play Console — ele faz.
- Subir um AAB com o plugin num teste interno; só então o Play Console libera
  criar os produtos no app. Criar os 4 ids acima como consumíveis.
- Testador de licença no Play Console pra comprar sem ser cobrado.
- Ainda NÃO há validação da compra no servidor (quem tem root consegue
  fingir compra). Próximo passo quando houver venda de verdade: validar o
  token no relay/LootLocker antes de creditar.
