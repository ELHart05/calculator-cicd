#!/usr/bin/env bash
# Sends a steady load to one service with hey, in a container.
# Usage: ./scripts/load.sh <service> <seconds> <clients> <requests per second per client> [body]
# Example: ./scripts/load.sh sum 120 2 5     (10 requests per second in total)
# Example: ./scripts/load.sh calculator 60 2 2 "10/2"     (another expression)
export MSYS_NO_PATHCONV=1   # Git Bash on Windows must not rewrite the URL
SVC=${1:-sum}
DUR=${2:-60}
CLIENTS=${3:-2}
QPS=${4:-5}
case "$SVC" in
  calculator) PORT=31000; BODY="(5+6)*2" ;;
  sum)        PORT=31001; BODY="2 3" ;;
  sub)        PORT=31002; BODY="5 3" ;;
  mul)        PORT=31003; BODY="12 3" ;;
  div)        PORT=31004; BODY="15 5" ;;
  *) echo "Unknown service: $SVC"; exit 1 ;;
esac
if [ -n "$5" ]; then BODY="$5"; fi
docker run --rm --add-host=host.docker.internal:host-gateway williamyeh/hey \
  -z "${DUR}s" -c "$CLIENTS" -q "$QPS" -m POST -d "$BODY" "http://host.docker.internal:$PORT/"
