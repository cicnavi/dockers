#!/usr/bin/env bash
#
# Runs a command (by default bash) in a new container, which is removed when the
# command ends: bin/dr.sh [VERSION] [USER_ID] [COMMAND]
# For example: bin/dr.sh 84 1000 "php -v"
#
# To enter a container which is already running, use bin/de.sh.

IMAGE=${1:-08}
USER_GROUP=${2:-0}

CMD=${3:-bash}

# Docker refuses to allocate a terminal when there is none, like in a pipe.
TTY=()
if [[ -t 0 && -t 1 ]]; then
  TTY=( -t )
fi

# $CMD is not quoted, so that it can hold a command with its arguments.
docker run --rm -i "${TTY[@]}" --user "$USER_GROUP":"$USER_GROUP" \
  -v ~/projects:/var/www/projects -w /var/www/projects \
  cicnavi/dap:"$IMAGE" $CMD
