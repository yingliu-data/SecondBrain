# SecondBrain

A personal AI assistant: the [IndexApp](https://github.com/yingliu-data/IndexApp) iPhone app
talking, through a Cloudflare tunnel, to an [OpenHands](https://docs.openhands.dev) agent-server
that runs on a local vLLM (or OpenAI, Anthropic, Gemini by profile) and calls MCP tools.

The design of record is [PLAN.md](PLAN.md) (draft 8). The previous custom engine was removed
on 2026-11-29; see the git history before that date.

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
                                 │                 │                 │
                                 ▼                 ▼                 ▼
                      secondbrain-llm (vLLM)   wcc-mcp :8765      tools (web_search MCP)
```

| Service | Image | Role |
|---|---|---|
| `llm` | `vllm/vllm-openai` | Qwen3-14B-AWQ, OpenAI-compatible on :8080 (`--profile local-llm`) |
| `openhands` | `ghcr.io/openhands/agent-server:<tag>` | the agent; conversations on `~/data/SecondBrain/openhands` |
| `tools` | built from `tools/Dockerfile` | the `assistant` MCP server: `web_search` |
| `cloudflared` | `cloudflare/cloudflared` | the tunnel; Cloudflare Access in front |

## Deployment

1. Copy `.env.example` to `.env` and fill it in (`OPENHANDS_IMAGE_TAG`, the two `OH_*` secrets,
   `CF_TUNNEL_TOKEN`, the wcc tokens, vendor keys).
2. `docker network create agent-net` once (wcc-mcp joins it).
3. `docker compose --profile local-llm up -d`.
4. `scripts/openhands-setup.py` (PLAN.md §3; written in milestone M1) creates the LLM profiles,
   registers the MCP servers, activates the `phone` agent profile and runs the smoke test.
5. Point the Cloudflare hostname at `secondbrain-openhands:8000`.

Upgrading OpenHands is a tag bump in `.env`, the setup script's schema check and smoke test,
then `docker compose up -d openhands`.

## Development

```bash
uv sync --all-packages                 # one workspace, one lock
cd tools && uv run pytest -n auto      # likewise ast-everything/
uvx ruff@0.14.0 check .
docker compose build tools
```

The side-by-side test flow (a second OpenHands on another port behind a quick tunnel) is
described in PLAN.md §7 and lands with milestone M1.
