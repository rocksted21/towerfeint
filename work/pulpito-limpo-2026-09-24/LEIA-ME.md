# Teste do púlpito de alcance — nível 1

Arte redesenhada pela ferramenta integrada image_gen, usando o púlpito original e as duas capturas do usuário como referências. Prompts completos em `prompts.md`.

## Aplicação

- Cena: `scenes/torres/Torre_Religiosos_Alcance.tscn`.
- Novas folhas: `tilesets/torres_recorte/Torre_Religiosos_Alcance_Nivel1/limpo_v1/idle.png` e `attack.png`.
- Quadros de 50×50, sprite visível de 46×48, paleta compartilhada de 28 cores, transparência real e redução nearest neighbor.
- Idle estático; ataque simplificado em três poses, distribuídas pelos mesmos nove quadros a 12 fps. A bênção coincide com o contato no quadro 3.
- A posição da torre e seus parâmetros de jogo continuam os mesmos. Níveis 2 e 3 não foram redesenhados neste teste.

## Original e restauração

As imagens originais `v3_idle.png`, `v3_attack.png` e `src/` permanecem em seus caminhos. Uma cópia adicional da pasta original e da cena foi salva em `../backups/pulpito-original-2026-09-24/`, a partir da raiz do projeto.

Para voltar à arte original sem afetar alterações futuras na cena, substitua somente estas duas referências no início de `Torre_Religiosos_Alcance.tscn`:

- `Torre_Religiosos_Alcance_Nivel1/limpo_v1/idle.png` → `Torre_Religiosos_Alcance_Nivel1/v3_idle.png`
- `Torre_Religiosos_Alcance_Nivel1/limpo_v1/attack.png` → `Torre_Religiosos_Alcance_Nivel1/v3_attack.png`

## Conferência

A comparação ampliada com nearest neighbor está em `antes-depois-6x.png`: original à esquerda, nova à direita. As poses estão em `poses-4x.png`. Dimensões, transparência, regiões dos quadros e preservação do restante da cena foram conferidas. O teste de aparência durante uma partida fica para o usuário.

`preparar.gd` reproduz a preparação mecânica da folha gerada: recorte do fundo magenta, redução de tamanho, paleta e montagem das animações. A construção usa a mesma base em todas as poses para evitar tremulação.
