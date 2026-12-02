#!/bin/sh
# Runs in the qwen3-coder container: makes $MODEL available on the Ollama
# server, loads it, and keeps the container alive as a place to chat from.
set -eu

rm -f /tmp/ready

echo "Pulling $MODEL through $OLLAMA_HOST"
ollama pull "$MODEL"

echo "Loading $MODEL"
ollama run "$MODEL" ""
ollama ps
touch /tmp/ready

# Stopping this container unloads the model from the server.
trap 'ollama stop "$MODEL"; exit 0' TERM INT
while :; do
  sleep 3600 &
  wait $!
done
