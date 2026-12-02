#!/bin/sh
# Runs in the qwen-code container: points Qwen Code at the Ollama container
# with the model and context size from .env, then starts the CLI.
#
# The values go in as system defaults, the lowest-precedence settings layer,
# so anything you change inside Qwen Code (saved in agent/home) still wins.
set -eu

export QWEN_CODE_SYSTEM_DEFAULTS_PATH=/tmp/qwen-defaults.json

jq -n --arg model "$MODEL" --argjson ctx "$CONTEXT_LENGTH" '{
  modelProviders: {
    openai: [{
      id: $model,
      name: "\($model) (Ollama)",
      envKey: "OLLAMA_API_KEY",
      baseUrl: "http://ollama:11434/v1",
      generationConfig: {
        contextWindowSize: $ctx,
        # A local model can take minutes to read a long prompt.
        timeout: 600000,
        streamIdleTimeoutMs: 600000,
        maxRetries: 1
      }
    }]
  },
  security: {auth: {selectedType: "openai"}},
  model: {name: $model},
  privacy: {usageStatisticsEnabled: false},
  general: {enableAutoUpdate: false}
}' >"$QWEN_CODE_SYSTEM_DEFAULTS_PATH"

exec qwen "$@"
