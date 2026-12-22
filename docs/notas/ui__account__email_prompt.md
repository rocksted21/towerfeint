# account/email_prompt.gd

## deslogar
2026-09-25: botão DESLOGAR na tela CONTA CONECTADA. Chama `Account.sign_out()`
e reabre a porta de ENTRAR no mesmo lugar. Atenção: o progresso local
(`user://progression.cfg`) fica no aparelho — a próxima conta que entrar nele
soma esse progresso na nuvem dela (regra de progression_cloud: posses = união).
