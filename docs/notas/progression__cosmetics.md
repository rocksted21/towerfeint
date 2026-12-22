# Notas de `scripts/progression/cosmetics.gd`

Texto completo dos comentários que o `.gd` só aponta (`## ver ...#ancora`).

<a id="cabecalho"></a>
## `cabecalho`

```
Posse/escolha/compra dos cosméticos genéricos (herói, núcleo, ultimate) num
módulo RefCounted que a Progression instancia (`Progression.cosmetics`).
Guarda em ProgressionStore.owned_cosmetics ("tipo:herói:id" -> true) e
chosen_cosmetics ("tipo:herói" -> id), seções "cosmeticos" (economia) e
"cosmeticos_equipados" (loadout) do save. A skin de TORRE ficou nos campos
antigos (skins_torre / skins_torre_equipadas) porque já estava em campo.
A moeda é uma só: `tower_skin_shards` ("cristais_torre" no save), lida por
Progression.crystals().
```

<a id="liberados"></a>
## `owned` e os ultimates liberados

`owned` tem uma exceção além do `padrao`: enquanto
`UltimateSkinCatalog.FREE_UNLOCK` estiver ligado, os ultimates de loja contam
como comprados (ver `data__ultimate_skin_catalog.md#liberados`).

O teste mora aqui, no módulo, e não na fachada `Progression`, porque
`set_selected` chama `owned` internamente — só na fachada, o item apareceria
comprado e não deixaria equipar.
