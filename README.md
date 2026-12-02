# ollama-qwen3-coder

A Docker Compose stack that runs the `qwen3-coder` model locally and gives you
three ways to use it: a terminal chat, the Qwen Code agent, and an
OpenAI-compatible API.

| Container | Role |
|---|---|
| `ollama` | Ollama server. Owns the model files and the API on `127.0.0.1:11434`. Starts with Docker. |
| `qwen3-coder` | The model. On start it downloads the model and loads it into the server; on stop it unloads it. |
| `qwen-code` | The [Qwen Code](https://github.com/QwenLM/qwen-code) agent. Started per project by the `./qwen` wrapper. |

## Requirements

- Docker with the Compose plugin.
- About 30 GB of disk: 19 GB for `qwen3-coder:30b` and 10 GB for the images.
- For GPU use: an NVIDIA card with its driver and `nvidia-container-toolkit`.
  Without one, remove `:compose.gpu.yaml` from `COMPOSE_FILE` in `.env`.
- The agent runs as uid 1000. If your user has another uid, change `user:` in
  `compose.yaml`.

## Setup

On Arch Linux, `./setup-host.sh` prepares the host once: it adds you to the
`docker` group, installs `nvidia-container-toolkit` and registers it with
Docker. It also clears the pacman package cache to free disk space; delete
that line if you want to keep the cache. Log out and in again afterwards.

Then start the stack:

```sh
docker compose up -d
```

The first start downloads the model, which takes a while. Follow it with
`docker compose logs -f qwen3-coder`. The stack is ready when
`docker compose ps` shows `qwen3-coder` as healthy.

Run `docker compose` from this directory: `COMPOSE_FILE` in `.env` is resolved
against the working directory.

## Use

Chat in the terminal:

```sh
docker exec -it qwen3-coder chat
```

Run the agent on a project:

```sh
cd ~/some/project
/path/to/ollama-qwen3-coder/qwen
```

The wrapper mounts the current directory into the agent container and passes
its arguments on to `qwen`, for example `qwen --continue` to resume the last
chat. Leave the agent with `/quit`.

Call the API, which follows the OpenAI format:

```sh
curl http://127.0.0.1:11434/v1/chat/completions \
  -H 'Content-Type: application/json' \
  -d '{"model": "qwen3-coder:30b", "messages": [{"role": "user", "content": "Hello"}]}'
```

## See what is loaded (`ollama ps`)

The `ollama` command lives inside the server container, so run it there:

```sh
docker exec ollama ollama ps
```

```
NAME               ID              SIZE      PROCESSOR          CONTEXT    RUNNER      UNTIL
qwen3-coder:30b    06c1097efce0    8.8 GB    22%/78% CPU/GPU    131072     llamacpp    29 minutes from now
```

`PROCESSOR` shows how the model is split between CPU and GPU, `CONTEXT` the
context window it was loaded with, and `UNTIL` when it is unloaded if nothing
uses it.

To type plain `ollama ps` on the host, add an alias to your shell
configuration. It makes every `ollama` subcommand (`list`, `run`, `stop`,
`show`) work the same way:

```sh
alias ollama='docker exec -it ollama ollama'
```

The same information is available from the API without Docker:

```sh
curl -s http://127.0.0.1:11434/api/ps
```

If the Ollama client is installed on the host, it talks to
`127.0.0.1:11434` by default, so `ollama ps` there reaches this server too.

## Settings

All settings are in `.env`:

| Variable | Meaning |
|---|---|
| `MODEL` | Model tag served by Ollama and used by the agent. |
| `CONTEXT_LENGTH` | Context window in tokens. Ollama allocates it and Qwen Code is told the same number. |
| `KEEP_ALIVE` | How long the model stays in memory after the last request. |
| `COMPOSE_FILE` | Compose files to combine. Remove `:compose.gpu.yaml` to run on the CPU only. |
| `QWEN_CODE_VERSION` | Version of the Qwen Code image. |

After changing `.env`, apply it with `docker compose up -d` and restart any
running agent: the agent reads the context size only when it starts.

Keep `CONTEXT_LENGTH` large for agent work. Qwen Code 0.29.1 starts compacting
the conversation at about 33,000 tokens below the window, and its own prompt
takes about 12,000, so a 65,536 window leaves little room to work in.

## Stop

```sh
docker compose stop qwen3-coder   # unload the model, keep the server
docker compose down               # stop everything, keep the downloaded model
```

After a reboot the server comes back with Docker, the model container does
not: run `docker compose up -d` again.
