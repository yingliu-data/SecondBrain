# SecondBrain

A personal AI assistant: the [IndexApp](https://github.com/yingliu-data/IndexApp) iPhone app
talking, through a Cloudflare tunnel, to an [OpenHands](https://docs.openhands.dev) agent-server
that runs on a local vLLM (or OpenAI, Anthropic, Gemini by profile) and calls MCP tools.

The design of record is [PLAN.md](PLAN.md) (draft 12). The previous custom engine was removed
in commit `8471cea`; the commit before it, `a01eaad`, is the last one that has it.

## Repos

| Repo | Purpose |
|---|---|
| [SecondBrain](https://github.com/yingliu-data/SecondBrain) | this repo: compose, the `tools` MCP server, the ast-everything library |
| [IndexApp](https://github.com/yingliu-data/IndexApp) | the iOS client (Swift, SwiftUI, SwiftData, WhisperKit on-device STT, system-voice TTS) |

## Architecture

```text
 iPhone app ──HTTPS + WebSocket──▶ cloudflared (tunnel + Access, service token)
                                        │
                                        ▼
                              openhands (agent-server)
                                 REST /api/* · WebSocket /sockets/events/{id}
                                 LLM profiles · MCP registry · agent profile `phone`
                                 │                              │
                                 ▼                              ▼
                      secondbrain-llm (vLLM,              tools (web_search MCP)
                      compose project `vllm`)
```

| Service | Where | Role |
|---|---|---|
| `openhands` | [docker-compose.yml](docker-compose.yml), `ghcr.io/openhands/agent-server:<tag>` | the agent; conversations on `~/data/SecondBrain/openhands/workspace`, profiles and the MCP registry on `~/data/SecondBrain/openhands/config` |
| `tools` | [docker-compose.yml](docker-compose.yml), built from `tools/Dockerfile` | the `assistant` MCP server: `web_search` |
| `cloudflared` | [docker-compose.yml](docker-compose.yml) | the tunnel; Cloudflare Access in front |
| `llm` | [vllm/docker-compose.yml](vllm/docker-compose.yml), `vllm/vllm-openai` | Qwen3-14B-AWQ, OpenAI-compatible on :8080, container `secondbrain-llm` |

The OpenHands session key is a root credential on the server (its API can run shell
commands), so the server is never reachable without Cloudflare Access in front; its port is
published on localhost only.

## Deployment

On the box, prod runs from `~/data/SecondBrain/` (its own `docker-compose.yml` and `.env`,
not a git checkout). The checkout and that directory are both compose project `secondbrain`,
so run `docker compose up` / `down` for it in `~/data/SecondBrain` only; the checkout builds
images. The steps for the switch from the old engine are in PLAN.md §7. From nothing:

1. Copy `.env.example` to `.env` and fill it in: `OPENHANDS_IMAGE_TAG`, the two `OH_*` secrets,
   `CF_TUNNEL_TOKEN`, and the key of each LLM vendor wanted in the app's model picker.
2. Create the two volume directories and give them to the image's user (uid 10001):
   `mkdir -p ~/data/SecondBrain/openhands/{workspace,config}` and
   `sudo chown 10001:10001 ~/data/SecondBrain/openhands/{workspace,config}`.
3. `docker compose up -d` starts `tools`, `openhands` and `cloudflared` and creates the
   networks.
4. `docker compose -f vllm/docker-compose.yml up -d` starts the local model (it joins the
   network made in step 3, and needs the model in `~/data/SecondBrain/hf_cache`). Wait until
   `secondbrain-llm` is healthy.
5. `scripts/openhands-setup.py --url http://127.0.0.1:8000 --env-file .env` creates the LLM
   profiles, the `assistant` MCP server and the `phone` agent profile, then runs the smoke
   test. It needs [uv](https://docs.astral.sh/uv/).
6. In the Cloudflare dashboard, route the hostname to `http://secondbrain-openhands:8000` and
   put it in the Access application that admits the app's service token. If the zone has a
   WAF rule that allow-lists paths for the hostname, it must allow `/api/profiles`,
   `/api/agent-profiles`, `/api/conversations*`, `/sockets/events/*` and `/health`
   (PLAN.md §7).

In the app: Server URL = the hostname, API Key = `OH_SESSION_API_KEYS_0`, plus the service
token's Client ID and Secret.

Upgrades are in PLAN.md §8: a new OpenHands tag passes `scripts/test-branch.sh` before prod's
`.env` names it.

## Development

```bash
uv sync --all-packages                 # one workspace, one lock
cd tools && uv run pytest -n auto      # likewise ast-everything/
uvx ruff@0.14.0 check .
docker compose build tools
```

`scripts/test-branch.sh <branch>` (or `--here` for the checkout as it is) runs a second
OpenHands with its own `tools` container next to prod, on `127.0.0.1:8001`: setup, smoke,
then a recreate check. It is reached like prod, through the prod cloudflared and Access, on
`secondbrain-test.yingliu.site`; `--down` stops it (PLAN.md §7).
