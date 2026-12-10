#!/usr/bin/env bash
# Starts an already-built image and has it load a page. The image is
# $SMOKE_IMAGE (how the shared docker-cicd workflow calls this) or the first
# argument:
#
#   docker build --load -t flaresolverr-smoke .
#   scripts/smoke-test.sh flaresolverr-smoke
set -euo pipefail

IMAGE="${1:-${SMOKE_IMAGE:-flaresolverr-smoke}}"
CN="smoke-flaresolverr-$$"

cleanup() { docker rm -f "$CN" >/dev/null 2>&1 || true; }
trap cleanup EXIT

fail() {
  echo "FAIL: $1"
  docker logs "$CN" 2>&1 | tail -40
  exit 1
}

# NET_RAW is dropped because that is how it runs in production.
docker run -d --name "$CN" --cap-drop NET_RAW -p 127.0.0.1::8191 "$IMAGE" >/dev/null
URL="http://$(docker port "$CN" 8191/tcp | head -1)"

# FlareSolverr starts the browser once before it opens the port, so a Chromium
# and chromedriver that do not match never get this far.
up=
for _ in $(seq 60); do
  if curl -fsS --max-time 5 "$URL/health" >/dev/null 2>&1; then up=1; break; fi
  [ "$(docker inspect -f '{{.State.Running}}' "$CN")" = true ] || fail "container exited"
  sleep 2
done
[ -n "$up" ] || fail "/health did not answer"
echo "ok: /health"

# The page is FlareSolverr's own index, so the test needs no outside site.
reply="$(curl -sS --max-time 120 -H 'Content-Type: application/json' \
  -d '{"cmd":"request.get","url":"http://localhost:8191/","maxTimeout":90000}' "$URL/v1")" \
  || fail "request.get got no reply"
if ! jq -e '.status == "ok" and .solution.status == 200 and (.solution.response | contains("FlareSolverr is ready"))' \
  <<<"$reply" >/dev/null; then
  printf '%s\n' "${reply:0:2000}"
  fail "request.get did not return the page"
fi
echo "ok: request.get, $(jq -r .solution.userAgent <<<"$reply")"

[ "$(docker exec "$CN" id -un)" = flaresolverr ] || fail "not running as flaresolverr"
echo "ok: runs as flaresolverr"
