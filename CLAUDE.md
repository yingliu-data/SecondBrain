# SecondBrain — Agent Configuration

> **IMPORTANT: All agent documents (project structure, skills, workflows) are centralized at:**
>
> **`/Users/sophia/Local Projects/.claude/SecondBrain-AGENT/`**
>
> Do NOT create or duplicate agent docs inside this repo's `.claude/` folder.

## Repos

| Repo | Local Path | GitHub |
|------|-----------|--------|
| **SecondBrain** (backend) | `/Users/sophia/Local Projects/SecondBrain/` | `github.com/yingliu-data/SecondBrain` |
| **IndexApp** (iOS) | `/Users/sophia/Local Projects/IndexApp/` | `github.com/yingliu-data/IndexApp` |

## Shape (PLAN.md draft 12)

The agent engine is the OpenHands agent-server (`openhands` in [docker-compose.yml](docker-compose.yml),
pinned by `OPENHANDS_IMAGE_TAG` in `.env`). The iPhone app talks to it directly through the
Cloudflare tunnel. This repo holds what surrounds it:

- [tools/](tools/) — the `assistant` MCP server OpenHands calls (`web_search`), `python -m tools_mcp.server`
- [ast-everything/](ast-everything/) — the AST/document index library on MongoDB Atlas (out of scope for the current plan; unused, untouched)
- [docker-compose.yml](docker-compose.yml) — openhands, tools, cloudflared (compose project `secondbrain`); [vllm/docker-compose.yml](vllm/docker-compose.yml) — vLLM (`secondbrain-llm`), its own project
- [scripts/openhands-setup.py](scripts/openhands-setup.py) — creates the LLM profiles, the MCP server and the `phone` agent profile, then smokes them; the only code that knows OpenHands' config shapes
- [scripts/test-branch.sh](scripts/test-branch.sh) — a second OpenHands next to prod on `127.0.0.1:8001` (setup, smoke, recreate check); `--here` uses the checkout as it is
- [PLAN.md](PLAN.md) — the design of record and the milestones

The previous engine (harness microVM guest, mcp-gateway, Temporal flows, the agent-api
FastAPI server with its skills, tenants and auth) was removed in commit `8471cea`; `a01eaad`
is the last commit that has it. The avatar page (robot.yingliu.site) has no backend until a later draft.

## Quick Reference

- Tests: one uv workspace (root `pyproject.toml` + the one `uv.lock`; members `tools`, `ast-everything`): `uv sync --all-packages` at the root, then `uv run pytest -n auto` in each member dir, separate runs as in CI ([.github/workflows/test.yml](.github/workflows/test.yml)); after a dependency change `uv lock` at the root
- Lint: `uvx ruff@0.14.0 check .`
- OpenHands API: `GET http://<server>/openapi.json` of the running container is the reference for the pinned version
- On the box, prod runs from `~/data/SecondBrain/` (not a checkout), the same compose project name as this repo: never `docker compose up` / `down` in the checkout there, it acts on prod's containers (PLAN.md §7)
- The OpenHands session key is a root credential (PLAN.md §0): nothing with it is exposed without Cloudflare Access in front
