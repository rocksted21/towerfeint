#!/bin/zsh
# uso: espera.sh nome=id ...  -> baixa south de cada um quando ficar pronto
cd "/Users/lucian/Projetos Rocksted/Arcane Feint/new-game-project"
for spec in "$@"; do
  n=${spec%%=*}; i=${spec#*=}
  until curl -sf -A "Mozilla/5.0" -o "arte_ideias/orc_porrada/${n}_south.png" "https://backblaze.pixellab.ai/file/pixellab-characters/6ad3528d-46f6-4d6e-b8b1-434c393314b7/${i}/rotations/south.png"; do sleep 20; done
  echo "$n pronto"
done
