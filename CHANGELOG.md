# Changelog

## Unreleased - 30 November 2026

### Server
- refactor!: remove the custom agent engine (harness microVM guest + protocol, agent-api host worker, mcp-gateway, Temporal flows, the agent-api FastAPI server with its skills, tenants, auth and the device tools). The engine is now the OpenHands agent-server (PLAN.md draft 12), driven directly by the iPhone app
- feat: `tools/`, the `assistant` MCP server (web_search over streamable HTTP) for OpenHands
- feat: `scripts/openhands-setup.py` creates the LLM profiles, the MCP server and the `phone` agent profile on a running OpenHands, and smoke-tests them over the WebSocket; `--verify-conversation` re-checks an old conversation
- feat: `scripts/test-branch.sh` runs a second OpenHands next to prod (setup, smoke, recreate check); `--image-tag` tests an upgrade first
- build: compose runs openhands, tools and cloudflared; vLLM moves to `vllm/docker-compose.yml` (24576 context, the GPU's limit); CI tests the `tools` and `ast-everything` members
- docs: README and CLAUDE.md describe the running stack and where prod runs
- BREAKING CHANGE: the avatar page (robot.yingliu.site) has no backend until a later draft; ElevenLabs is gone from the docs (the app speaks with the system voice)

## 0.12.5 - 23 July 2026

### Server
- feat: traceable session ids — `make_session_id()` now yields `sess_2026-07-23_140905_a1b2` (UTC date-time + short suffix) instead of an opaque hex string
- feat: raise tool budget to 10 everywhere — `MAX_TOOLS` default, `MAX_TOOL_CALLS_PER_TURN` in docker-compose, and all tenants in `tenants.json.example` (deployed `data/tenants.json` must be updated manually on the server)

## 0.12.4 - 23 July 2026

### Server
- feat: agent loop always ends the turn with a real outcome message. On tool-budget exhaustion it makes one final no-tools LLM call summarizing success/failure from the tool results (deterministic "Tools run: …" line as fallback); mid-loop LLM failures now report which tools already ran; an empty final LLM reply no longer results in a blank response to the client

## 0.12.3 - 10 May 2026

### Server
- fix: `avatar_control.plan_movement` planner `max_tokens` 2048 → 6000. With thinking disabled the model emits pure JSON, but full keyframe arrays for multi-step actions like "dance" are ~3-4K tokens (16 joints × 4-8 keyframes); 2048 truncated mid-output. 6000 fits comfortably within the 24K context window.

## 0.12.2 - 9 May 2026

### Server
- feat: bump vLLM `--max-model-len` to 32K (Qwen3-14B native context); drop `--max-num-seqs` to 4 to keep KV-cache pressure manageable on the RTX 5080
- fix: `avatar_control.plan_movement` — disable Qwen3 thinking on the planner LLM call (`chat_template_kwargs={"enable_thinking": false}`) so the full 2048-token budget is available for keyframe JSON instead of being burned on internal reasoning
- feat: `LLMProvider.chat_completion` accepts an optional `chat_template_kwargs` to forward Qwen3 chat-template options to vLLM

## 0.12.1 - 9 May 2026

### Server
- feat: switch to local-vLLM-only LLM provider; remove Gemini cloud fallback and quota tracking
- fix: enable vLLM `--enable-auto-tool-choice`, `--tool-call-parser=hermes`, `--reasoning-parser=qwen3` so iOS chat and `/api/v1/guest/chat` tool calls succeed
- fix: `avatar_control.plan_movement` — bump planner `max_tokens` to 2048 to avoid truncated keyframe JSON; strip Qwen3 `<think>` reasoning blocks before parsing
- chore: drop `GEMINI_API_KEY` from agent-api env and remove the secret-sync step from the deploy workflow

## 0.12.0 - 3 April 2026

### Server
- feat: avatar_control skill with predefined pose library (wave, point, dab, T-pose, rest, hands_up, superhero)
- feat: unauthenticated guest chat endpoint (`/api/v1/guest/chat`) with SSE streaming
- feat: guest session management with rate limiting (60s TTL, 10 messages, 3 sessions/IP/hour)
- feat: `avatar_command` SSE event type emitted from agent loop for real-time pose control
- feat: CORS middleware for pose-spatial-studio frontend origins

## 0.11.2 - 24 March 2026

### iOS App
- chore: rename project branding from FingerApp to IndexApp

### Docs
- docs: update README, PLAN, and CLAUDE references from FingerApp to IndexApp and new GitHub repo path

## 0.11.1 - 18 March 2026

### Server
- fix: replace DuckDuckGo Instant Answer API with actual web search via `duckduckgo-search` library

### Docs
- docs: update README.md and PROJECT_STRUCTURE.md for WhisperKit STT (replacing ElevenLabs STT)

## 0.11.0 - 23 February 2026

### Server
- feat: LLM retry with exponential backoff (3 attempts, 1s/2s/4s) before cloud fallback
- feat: graceful SSE error when LLM is completely unavailable (no crash)
- feat: dcgm-exporter GPU monitoring container in docker-compose.yml

### iOS App
- feat: network retry with exponential backoff (3 attempts) for transient errors and 502/503/504
- feat: user-friendly error messages for auth failures, timeouts, and network issues
- feat: fresh HMAC signature per retry attempt (prevents stale timestamp rejections)

## 0.10.1 - 1 March 2026

### Server
- feat: email skill with IMAP sync (Gmail, Hotmail, improx), junk filtering, SQLite cache, FTS search, and SMTP reply

## 0.10.0 - 23 February 2026

### iOS App
- feat: Keychain credential storage replacing hardcoded API keys (server URL, API key, CF Access, ElevenLabs)
- feat: Settings UI with editable server URL, connection test button, and secure credential fields
- feat: first-launch detection opens Settings tab when credentials not configured
- feat: offline handling with health check before sending (graceful error messages)
- feat: setup-required banner in Settings when credentials are missing

### Server
- feat: SQLite session persistence replacing in-memory dict (survives container restart)
- feat: session CRUD endpoints (GET /api/v1/sessions, DELETE /api/v1/sessions/{id})
- feat: configurable SESSION_BACKEND ("sqlite" default, "memory" fallback)

## 0.9.0 - 23 February 2026

### iOS App
- feat: live transcription via ElevenLabs WebSocket streaming STT (real-time partial transcripts)
- feat: ElevenLabs TTS replacing AVSpeechSynthesizer for natural voice output
- fix: SSE stream hang when backend returns non-200 (defer isProcessing reset)
- refactor: code cleanup across all Swift files (remove dead code, fix force unwraps, tighten closures)

## 0.8.1 - 22 February 2026

### iOS App
- feat: text-to-speech (TTS) with AVSpeechSynthesizer for assistant responses
- feat: speaker toggle in Settings with persistent @AppStorage
- feat: TTS auto-speaks responses when speaker is enabled
- feat: TTS stops when user starts voice recording
- fix: audio session updated to .playAndRecord for STT/TTS compatibility
- feat: markdown stripping for cleaner TTS output

## 0.8.0 - 22 February 2026

### iOS App
- fix: keyboard dismissal with interactive scroll and tap gesture
- fix: multiline text input with auto-growing TextField(axis: .vertical)
- feat: scroll fade effect at top using iOS 26 scrollEdgeEffectStyle
- feat: multi-conversation support with SwiftData persistence
- feat: conversation list with create/switch between chats
- feat: NavigationStack with Liquid Glass back button
- feat: markdown rendering in assistant message bubbles
- feat: interactive choice buttons for LLM option responses
- feat: image upload "+" button placeholder (Coming Soon)
- feat: device vs server skill badges in Skills view

### Server
- fix: system prompt enforces shorter, plain-text responses
- fix: reduce max response tokens from 1024 to 512

## 0.7.1 - 22 February 2026

- Finger: Fix push-to-talk mic gesture (view identity preservation)
- Finger: Add debug log viewer in Settings → Developer
- Finger: Backend request/response logging via DebugLog

## 0.7.0 - 22 February 2026

- Finger: iOS 26 Liquid Glass effect on all surfaces (native .glassEffect API)
- Finger: Native TabView with auto Liquid Glass tab bar
- Finger: Add New Skill chatbot connected to real LLM
- Finger: Hardcoded credentials, removed server config from Settings UI
- Finger: Code cleanup across all views

## 0.6.0 - 22 February 2026

- Finger: Glass effect on all surfaces, Add New Skill chat flow, configurable server URL and API key
- Finger: Voice input via long-press mic button with on-device speech recognition

## 0.5.0 - 22 February 2026

- Finger: Dark-first UI with glass-morphism, emerald accents, tab bar, Skills and Settings views

## 0.4.1 - 22 February 2026

- Finger: Add required Info.plist privacy descriptions for Calendar, Reminders, and Contacts

## 0.4.0 - 21 February 2026

- Finger: On-device tool executors for Calendar, Reminders, Contacts, and Clipboard

## 0.3.0 - 21 February 2026

- Finger iOS client: SwiftUI chat app with HMAC auth, SSE streaming, and Cloudflare Access headers

## 0.2.0 - 21 February 2026

- Agent API: Modular architecture with skills system, native LLM function calling, and CRUD skills API

## 0.1.1 - 20 February 2026

- Agent API: Full agent loop with auth, tool calls, SSE streaming, and prompt injection defense

## 0.1.0 - 20 February 2026

- Infrastructure: Add GitHub Actions CI/CD deploy workflow, docker-compose, and agent-api stub
