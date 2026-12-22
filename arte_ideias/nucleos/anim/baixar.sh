#!/bin/bash
# uso: baixar.sh <job> <nome>  -> anim/<nome>_0..8.png
job=$1; name=$2
for t in $(seq 1 60); do c=$(curl -s -o /dev/null -w '%{http_code}' "https://api.pixellab.ai/mcp/images/$job/download?index=0"); [ "$c" = 200 ] && break; sleep 10; done
for i in $(seq 0 8); do curl -s -o "anim/${name}_$i.png" "https://api.pixellab.ai/mcp/images/$job/download?index=$i"; done
echo "$name $c"
