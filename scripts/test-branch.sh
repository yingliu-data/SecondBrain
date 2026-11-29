#!/usr/bin/env bash
# Run a SecondBrain branch next to prod: a second OpenHands with its own tools container.
#
#   scripts/test-branch.sh <branch> [--image-tag <tag>]   build, start, set up, smoke, recreate check
#   scripts/test-branch.sh --here   [--image-tag <tag>]   the same from this checkout as it is (no fetch)
#   scripts/test-branch.sh --down                         stop the test containers
#
# Prod (secondbrain-openhands, secondbrain.yingliu.site) is never touched:
#   - the branch is checked out in a separate worktree (../SecondBrain-test)
#   - secondbrain-test-openhands runs on 127.0.0.1:$PORT with its own two volumes under
#     $DATA and its own session key in $KEY_FILE; secondbrain-test-tools runs beside it
#   - it shares the prod LLM (secondbrain-llm) and reads the vendor keys from prod's .env
#   - --image-tag tests another OpenHands image before prod's .env names it (PLAN.md §8)
#
# No quick tunnel: the session key is a root credential (PLAN.md §0), so the test stack
# is reached like prod, through the prod cloudflared and Cloudflare Access. Route
# secondbrain-test.yingliu.site to http://secondbrain-test-openhands:8000 once in the
# Cloudflare dashboard, inside the same Access application.
#
# The containers keep running when the script ends. On the phone: Server URL = the test
# hostname, API key = cat $KEY_FILE, Model = vllm. Stop them with --down.
#
# Env overrides:
#   PORT=8001                     host port (localhost only)
#   PROD_DIR=~/data/SecondBrain   where prod's .env lives
#   FRESH=1                       wipe the test volumes (conversations, profiles) first
set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PORT="${PORT:-8001}"
PROD_DIR="${PROD_DIR:-$HOME/data/SecondBrain}"
TEST_DIR="${TEST_DIR:-$HOME/data/SecondBrain-test}"
DATA="$TEST_DIR/openhands"                # workspace/ and config/, owned by uid 10001
KEY_FILE="$TEST_DIR/openhands.key"        # the test session key (the phone's API key)
SECRET_FILE="$TEST_DIR/openhands.secret"  # OH_SECRET_KEY: stable, it encrypts the stored LLM keys
NAME=secondbrain-test-openhands
TOOLS=secondbrain-test-tools
TOOLS_IMAGE=secondbrain-tools:test
OLD=(secondbrain-test-agent-api secondbrain-test-agent-api-mcp-gateway)   # the old engine's test containers
WT="$(dirname "$REPO")/SecondBrain-test"
NET_PUBLIC=secondbrain_tunnel_network    # cloudflared and tools; lets -p publish the port
NET_LLM=secondbrain_llm_internal         # secondbrain-llm
OH_UID=10001                             # the image's user `openhands`
HOSTNAME_TEST=secondbrain-test.yingliu.site

log() { printf '\033[1;34m==>\033[0m %s\n' "$*"; }
die() { printf '\033[1;31merror:\033[0m %s\n' "$*" >&2; exit 1; }
usage() { sed -n '2,27p' "$0" | sed 's/^# \{0,1\}//'; exit 1; }

remove() {
  local c
  for c in "$@"; do
    if docker ps -a --format '{{.Names}}' | grep -qx "$c"; then
      log "Removing $c"
      # stop first (SIGTERM): OpenHands then gives up its conversation leases. After a
      # kill, a conversation answers 404 for about a minute (PLAN.md §10 item 10).
      docker stop "$c" >/dev/null 2>&1 || true
      docker rm -f "$c" >/dev/null
    fi
  done
}

BRANCH="" HERE=0 IMAGE_TAG=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --down) remove "$NAME" "$TOOLS" "${OLD[@]}"; exit 0 ;;
    --here) HERE=1 ;;
    --image-tag) IMAGE_TAG="${2:-}"; [[ -n "$IMAGE_TAG" ]] || die "--image-tag needs a tag"; shift ;;
    -*) usage ;;
    *) [[ -z "$BRANCH" ]] || usage; BRANCH="$1" ;;
  esac
  shift
done
[[ -n "$BRANCH" || "$HERE" == 1 ]] || usage
[[ -z "$BRANCH" || "$HERE" == 0 ]] || die "give a branch or --here, not both"

command -v docker >/dev/null || die "docker not found"
command -v uv >/dev/null || die "uv not found (it runs scripts/openhands-setup.py)"
for n in "$NET_PUBLIC" "$NET_LLM"; do
  docker network inspect "$n" >/dev/null 2>&1 || die "docker network $n missing - is the prod stack up?"
done
[[ -f "$PROD_DIR/.env" ]] || die "$PROD_DIR/.env not found (the vendor keys are read from it)"

# ── 1. Source tree ──────────────────────────────────────────
if [[ "$HERE" == 1 ]]; then
  WT="$REPO"
  log "Using this checkout as it is: $WT @ $(git -C "$WT" rev-parse --short HEAD) (+ local changes)"
else
  log "Fetching origin/$BRANCH"
  git -C "$REPO" fetch -q origin "$BRANCH" || die "branch '$BRANCH' not found on origin"
  # Resolve here: FETCH_HEAD is per worktree, so the test worktree cannot see it.
  REV="$(git -C "$REPO" rev-parse FETCH_HEAD)"
  if [[ -d "$WT" ]]; then
    git -C "$WT" checkout -q --detach "$REV" \
      || die "could not check out $REV in $WT (local changes there? git -C $WT status)"
  else
    git -C "$REPO" worktree add -q --detach "$WT" "$REV"
  fi
  log "Worktree $WT @ $(git -C "$WT" rev-parse --short HEAD) ($(git -C "$WT" log -1 --format=%s))"
fi
SETUP="$WT/scripts/openhands-setup.py"
[[ -f "$SETUP" && -f "$WT/tools/Dockerfile" ]] || die "this tree has no scripts/openhands-setup.py or tools/Dockerfile"

# ── 2. Images ───────────────────────────────────────────────
# The tag: --image-tag, else prod's .env, else the tree's .env.example while prod has none.
env_tag() { [[ -f "$1" ]] && sed -n 's/^OPENHANDS_IMAGE_TAG=\([^[:space:]#]*\).*/\1/p' "$1" | head -1; }
[[ -n "$IMAGE_TAG" ]] || IMAGE_TAG="$(env_tag "$PROD_DIR/.env" || true)"
[[ -n "$IMAGE_TAG" ]] || IMAGE_TAG="$(env_tag "$WT/.env.example" || true)"
[[ -n "$IMAGE_TAG" ]] || die "no OpenHands image tag: pass --image-tag"
IMAGE="ghcr.io/openhands/agent-server:$IMAGE_TAG"

remove "${OLD[@]}" "$NAME" "$TOOLS"
log "Building $TOOLS_IMAGE (context: repo root)"
DOCKER_BUILDKIT=1 docker build -q -t "$TOOLS_IMAGE" -f "$WT/tools/Dockerfile" "$WT" >/dev/null
log "Pulling $IMAGE"
docker pull -q "$IMAGE" >/dev/null || die "could not pull $IMAGE"

# ── 3. Volumes and keys ─────────────────────────────────────
# The dirs belong to uid 10001, so a container does the wipe and the chown.
mkdir -p "$TEST_DIR"
if [[ "${FRESH:-0}" == 1 && -d "$DATA" ]]; then
  log "FRESH=1: wiping $DATA"
  docker run --rm -v "$TEST_DIR:/d" alpine rm -rf /d/openhands
fi
mkdir -p "$DATA/workspace" "$DATA/config"
docker run --rm -v "$DATA:/d" alpine chown "$OH_UID:$OH_UID" /d/workspace /d/config
for f in "$KEY_FILE" "$SECRET_FILE"; do
  [[ -s "$f" ]] || { (umask 077; openssl rand -hex 32 >"$f"); log "New key in $f"; }
done
export OH_SESSION_API_KEYS_0; OH_SESSION_API_KEYS_0="$(cat "$KEY_FILE")"   # openhands-setup.py reads it

# ── 4. Run ──────────────────────────────────────────────────
start_openhands() {
  docker run -d --name "$NAME" \
    --network "$NET_PUBLIC" -p "127.0.0.1:$PORT:8000" \
    -v "$DATA/workspace:/workspace" \
    -v "$DATA/config:/home/openhands/.openhands" \
    -e OH_SESSION_API_KEYS_0 \
    -e OH_SECRET_KEY="$(cat "$SECRET_FILE")" \
    -e OH_ENABLE_VSCODE=false \
    "$IMAGE" >/dev/null
  docker network connect "$NET_LLM" "$NAME"
  local i
  for i in $(seq 60); do
    curl -fsS "http://127.0.0.1:$PORT/health" >/dev/null 2>&1 && return 0
    docker ps --format '{{.Names}}' | grep -qx "$NAME" || { docker logs "$NAME" 2>&1 | tail -40; die "$NAME exited"; }
    sleep 1
  done
  docker logs "$NAME" 2>&1 | tail -40; die "no /health from $NAME after 60s"
}

# tools first: a chat created while it does not answer has no web search (PLAN.md §10 item 8)
log "Starting $TOOLS"
docker run -d --name "$TOOLS" --network "$NET_PUBLIC" "$TOOLS_IMAGE" >/dev/null
for i in $(seq 30); do
  docker exec "$TOOLS" python -c 'import socket; socket.create_connection(("127.0.0.1", 8000), 2).close()' 2>/dev/null && break
  [[ $i == 30 ]] && { docker logs "$TOOLS" 2>&1 | tail -30; die "$TOOLS does not answer on port 8000 after 30s"; }
  sleep 1
done
log "Starting $NAME on 127.0.0.1:$PORT ($IMAGE)"
start_openhands

# ── 5. Setup and smoke ──────────────────────────────────────
SETUP_ARGS=(--url "http://127.0.0.1:$PORT")
OUT="$(mktemp)"; trap 'rm -f "$OUT"' EXIT
uv run -q --script "$SETUP" "${SETUP_ARGS[@]}" \
  --tools-url "http://$TOOLS:8000/mcp/assistant" \
  --env-file "$PROD_DIR/.env" | tee "$OUT" \
  || die "setup or smoke failed (logs: docker logs $NAME)"
CID="$(sed -n 's/^conversation_id=//p' "$OUT")"
[[ -n "$CID" ]] || die "the setup script printed no conversation id"

# ── 6. Recreate check ───────────────────────────────────────
# An image bump or an .env change recreates the container: the profiles, the MCP entry
# and the conversation must come back from the two volumes, and the chat must still search.
# Stopped the way `docker compose up -d` stops it: SIGTERM, then removed.
log "Recreating $NAME on the same volumes"
docker stop "$NAME" >/dev/null
docker rm "$NAME" >/dev/null
start_openhands
uv run -q --script "$SETUP" "${SETUP_ARGS[@]}" --verify-conversation "$CID" \
  || die "the recreate check failed (logs: docker logs $NAME)"

cat <<EOF

  Tree     $WT @ $(git -C "$WT" rev-parse --short HEAD)
  Image    $IMAGE
  Local    http://127.0.0.1:$PORT
  Public   https://$HOSTNAME_TEST   (once routed to http://$NAME:8000 in Cloudflare, inside Access)

  IndexApp -> Settings
    Server URL : https://$HOSTNAME_TEST
    API key    : cat $KEY_FILE
    Model      : vllm

  The test containers keep running. Stop them: scripts/test-branch.sh --down

EOF
