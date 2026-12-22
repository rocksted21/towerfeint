# Notas de `scripts/ui/lang/lang_translation.gd`

<a id="cabecalho"></a>
## `cabecalho`

Ordem da busca (primeira que achar vence), com cache por texto:
1. chave EXATA;
2. chave sem acento e em caixa alta — cobre o `UIKit.fold_accents` da fonte
   pixel ("OPCOES") e o `.to_upper()`/`.capitalize()` do código. A resposta
   volta na mesma caixa do texto que chegou;
3. MOLDE: chave com `%d`, `%s`, `%.1f` ou `{n}` vira regex. "TORRE NÍVEL 3!"
   casa com "TORRE NÍVEL %d!". O que cai no buraco também é traduzido
   ("MENTIR: CAPTURAR" -> "BLUFF: CAPTURE"). Molde com mais letra fixa ganha;
   empate, o de menos buracos. Molde sem letra nenhuma ("%s: %s.") é ignorado;
4. linha a linha (`\n`), só o texto fora das tags de bbcode, e pedaço a
   pedaço entre os separadores "  •  ", " · " e " — ".

Custo: só existe com o inglês ligado (em PT o objeto nem está no servidor).
Texto que muda sozinho (relógio) passa uma vez por molde e fica no cache;
o cache zera acima de CACHE_MAX pra não crescer sem fim.
