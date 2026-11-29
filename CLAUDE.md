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

## Shape (PLAN.md draft 8)

The agent engine is the OpenHands agent-server (`openhands` in [docker-compose.yml](docker-compose.yml),
pinned by `OPENHANDS_IMAGE_TAG` in `.env`). The iPhone app talks to it directly through the
Cloudflare tunnel. This repo holds what surrounds it:

- [tools/](tools/) — the `assistant` MCP server OpenHands calls (`web_search`), `python -m tools_mcp.server`
- [ast-everything/](ast-everything/) — the AST/document index library on MongoDB Atlas (out of scope for the current plan; unused, untouched)
- [docker-compose.yml](docker-compose.yml) — vLLM (`secondbrain-llm`), openhands, tools, cloudflared
- [PLAN.md](PLAN.md) — the design of record and the milestones; `scripts/openhands-setup.py` (M1, not yet written) creates the LLM profiles, MCP servers and agent profile

The previous engine (harness microVM guest, mcp-gateway, Temporal flows, the agent-api
FastAPI server with its skills, tenants and auth) was removed on 2026-11-29; `git log` before
that date has it. The avatar page (robot.yingliu.site) has no backend until a later draft.

## Quick Reference

- Tests: one uv workspace (root `pyproject.toml` + the one `uv.lock`; members `tools`, `ast-everything`): `uv sync --all-packages` at the root, then `uv run pytest -n auto` in each member dir, separate runs as in CI ([.github/workflows/test.yml](.github/workflows/test.yml)); after a dependency change `uv lock` at the root
- Lint: `uvx ruff@0.14.0 check .`
- OpenHands API: `GET http://<server>/openapi.json` of the running container is the reference for the pinned version
