extends RefCounted
class_name RankingEmptyText
## ranking_empty_text.gd — o que escrever quando a lista do ranking volta VAZIA.
##
## Vazio tem três motivos diferentes e a tela dizia "SEM REDE" pros três, o que
## acusava a internet quando o problema era não ter ninguém pontuado ainda.
## ver docs/notas/ranking__ranking.md#top-online

static func para_lista() -> String:
	if not Ranking.online_enabled():
		return "RANKING OFFLINE"
	# Falou com o servidor e ele devolveu lista vazia: o ranking existe, só não
	# tem ninguém nele ainda.
	if Ranking.top_online:
		return "SEJA O PRIMEIRO"
	return "SEM REDE"
