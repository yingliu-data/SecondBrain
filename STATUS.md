# Where the project stands

Last updated: 30 November 2026

## In one paragraph

The iPhone app now talks to a new assistant engine called OpenHands. The old engine we wrote
ourselves is switched off for the phone, but it is still running in the background for one
week, in case we need to go back. Everything works: chatting, web search, and getting a reply
after the phone was locked.

## How it works now

```text
iPhone app  →  Cloudflare (the gate)  →  OpenHands (the assistant)  →  the AI model
                                              ↓
                                         web search tool
```

- **The app** sends your message and shows the reply as it is written.
- **Cloudflare** lets in only the phone. It checks two things: a firewall rule (which
  addresses may be called) and a service token (who is calling).
- **OpenHands** keeps the conversations and runs the assistant.
- **The AI model** runs on our own machine (`vllm`). Gemini is a second choice, picked in the
  app's Settings under "Model".

## What is finished

| Step | What it was | Done |
|---|---|---|
| M1 | Set up OpenHands next to the old engine and test it | 29 Nov |
| M2 | Rewrite the iPhone app for OpenHands | 30 Nov |
| M3 | Update the documents | 30 Nov |
| M4 | Switch the real ("prod") server to OpenHands | 30 Nov |

## What is still to do

| When | What | Who |
|---|---|---|
| Any time | Merge the app's pull request (IndexApp #10) | You, or ask Claude |
| From 7 Dec | Clean-up: remove the old engine for good | On the server, with a dry run first |
| Later | Write the assistant's real personality (now a two-line placeholder) | You give the wording |
| Later | M5: bring back the wcc tools | |
| Later | M6: run OpenHands inside OpenShell | |

## If something breaks before 7 December

We can go back to the old engine. Three things, all needed:

1. In Cloudflare, point `secondbrain.yingliu.site` back to `http://secondbrain-agent-api:8000`.
2. In Cloudflare's firewall rule, put the old list of allowed addresses back
   (`/health`, `/api/v1/chat`, `/api/v1/tool-result`, `/api/v1/skills`).
3. Put the old app build back on the phone (the one archived from the `main` branch).

After the clean-up on 7 December, going back is no longer possible this way.

## Things worth knowing

- **Two servers, two keys.** The real server is `secondbrain.yingliu.site`. The test server is
  `secondbrain-test.yingliu.site` and is switched off right now. Each has its own API key.
- **A chat lives on the server it was started on.** Old chats in the app start fresh on the
  new server; the earlier messages stay on the phone but the assistant does not remember them.
- **"Cloudflare Access refused the request" can be misleading.** The app shows it for any
  refusal by Cloudflare. If the two Cloudflare values are right, look at the firewall rule.
- **If the server is restarted**, a chat may say "Server restarting…" for up to a minute.
  Nothing is lost.
- **The local model is small.** It sometimes misunderstands a vague follow-up such as
  "search again". Asking more precisely, or choosing Gemini, helps.
- **The API key is powerful.** Whoever has it can run commands on the server. It is never
  reachable without Cloudflare in front.

## Where to find things

| What | Where |
|---|---|
| The full design and every detail | [PLAN.md](PLAN.md) |
| How to install from nothing | [README.md](README.md) |
| How to connect and debug the app | `DEV_README.md` in the IndexApp repo |
| The real server's files | `~/data/SecondBrain/` on the server (compose file and `.env`) |
| The old engine's compose file (kept for going back) | `~/data/SecondBrain/docker-compose.yml.old-engine` |
| Set up or check a server | `scripts/openhands-setup.py` |
| Start or stop the test server | `scripts/test-branch.sh` (`--down` to stop) |
