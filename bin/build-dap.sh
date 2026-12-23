#!/usr/bin/env bash

set -e
shopt -s extglob

CURRENT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" >/dev/null 2>&1 && pwd )"
# 74, 80 and 81 are frozen: their images stay on Docker Hub as they are, and are
# not rebuilt.
MI_TAGS=( "82" "83" "84" "85" "86" "08" )

# Bake resolves the paths in docker-bake.hcl from the current directory.
cd "$CURRENT_DIR"/..

docker login

for MI_TAG in "${MI_TAGS[@]}"; do
  if [[ -f dap/"$MI_TAG"/Dockerfile ]]; then
    docker build -t cicnavi/dap:"$MI_TAG" -f dap/"$MI_TAG"/Dockerfile dap
  else
    # Versions without their own Dockerfile use the shared one.
    docker buildx bake -f dap/docker-bake.hcl "$MI_TAG"
  fi
  docker push cicnavi/dap:"$MI_TAG"
done
