#!/usr/bin/env bash
# web-crawl skill helper: scrape / crawl / search via an HTTP backend.
# Works on Claude Code Web (no MCP needed — just curl).
#
# Backends supported, auto-detected from $CRAWL_API_URL:
#   * Firecrawl  (api.firecrawl.dev or any *firecrawl* host) — v2 API shape
#   * This repo's self-hosted service                        — /scrape /crawl /search
#
# Env:
#   CRAWL_API_URL   base URL of the backend (required)
#   CRAWL_API_KEY   bearer token (required for Firecrawl; optional for self-host)
#
# Firecrawl v2 endpoint shapes (/v2/scrape, /v2/crawl, /v2/search) are per the
# Firecrawl docs as of 2026-05; verify if Firecrawl bumps its API version.
set -euo pipefail

cmd="${1:-}"; arg="${2:-}"; limit="${3:-25}"

die() { echo "error: $*" >&2; exit 1; }

# Print help without requiring any env var.
if [[ -z "$cmd" || "$cmd" == "-h" || "$cmd" == "--help" || "$cmd" == "help" ]]; then
  cat >&2 <<'USAGE'
usage: crawl.sh <scrape|crawl|search> <arg> [limit]
  scrape <url>            fetch one page as markdown
  crawl  <url> [limit]    recursively crawl a site (default limit 25 pages)
  search <query>          web search
env: CRAWL_API_URL (required), CRAWL_API_KEY (optional/self-host, required Firecrawl)
USAGE
  exit 2
fi

command -v jq >/dev/null 2>&1 || die "jq is required (install jq, or call the Stage 2 service /scrape directly with curl)"

# On Claude Code Web each Bash call is a fresh shell, so exported env vars don't
# persist. Load config from a .env next to the skill if present (copy .env.example).
skill_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
[[ -f "$skill_dir/.env" ]] && set -a && . "$skill_dir/.env" && set +a

: "${CRAWL_API_URL:?Set CRAWL_API_URL (export it, or create $skill_dir/.env from .env.example)}"
base="${CRAWL_API_URL%/}"

# Detect backend flavor.
flavor="self"
case "$base" in
  *firecrawl*) flavor="firecrawl" ;;
esac

auth=()
if [[ -n "${CRAWL_API_KEY:-}" ]]; then
  auth=(-H "Authorization: Bearer ${CRAWL_API_KEY}")
fi

need_arg() { [[ -n "$arg" ]] || die "missing argument for '$cmd'"; }

# URL-encode for query strings (search).
urlenc() { jq -rn --arg s "$1" '$s|@uri'; }

case "$cmd" in
  scrape)
    need_arg
    if [[ "$flavor" == "firecrawl" ]]; then
      curl -fsS "${auth[@]}" -H 'Content-Type: application/json' \
        -X POST "${base}/v2/scrape" \
        -d "$(jq -nc --arg url "$arg" '{url:$url, formats:["markdown"]}')"
    else
      curl -fsS "${auth[@]}" -H 'Content-Type: application/json' \
        -X POST "${base}/scrape" \
        -d "$(jq -nc --arg url "$arg" '{url:$url}')"
    fi
    ;;

  crawl)
    need_arg
    if [[ "$flavor" == "firecrawl" ]]; then
      # Firecrawl crawl is async: kick off, then poll the returned id.
      start=$(curl -fsS "${auth[@]}" -H 'Content-Type: application/json' \
        -X POST "${base}/v2/crawl" \
        -d "$(jq -nc --arg url "$arg" --argjson lim "$limit" \
              '{url:$url, limit:$lim, scrapeOptions:{formats:["markdown"]}}')")
      id=$(echo "$start" | jq -r '.id // empty')
      [[ -n "$id" ]] || { echo "$start"; die "no crawl id returned"; }
      for _ in $(seq 1 60); do
        out=$(curl -fsS "${auth[@]}" "${base}/v2/crawl/${id}")
        status=$(echo "$out" | jq -r '.status // empty')
        [[ "$status" == "completed" ]] && { echo "$out"; exit 0; }
        [[ "$status" == "failed" ]] && { echo "$out"; die "crawl failed"; }
        sleep 3
      done
      echo "$out"; die "crawl timed out (still $status)"
    else
      curl -fsS "${auth[@]}" -H 'Content-Type: application/json' \
        -X POST "${base}/crawl" \
        -d "$(jq -nc --arg url "$arg" --argjson lim "$limit" '{url:$url, limit:$lim}')"
    fi
    ;;

  search)
    need_arg
    if [[ "$flavor" == "firecrawl" ]]; then
      curl -fsS "${auth[@]}" -H 'Content-Type: application/json' \
        -X POST "${base}/v2/search" \
        -d "$(jq -nc --arg q "$arg" '{query:$q}')"
    else
      curl -fsS "${auth[@]}" "${base}/search?q=$(urlenc "$arg")"
    fi
    ;;

  *) die "unknown command '$cmd' (use scrape|crawl|search)" ;;
esac
