---
name: web-crawl
description: >-
  Crawl, scrape, and search the web during research. Use when the user asks to
  crawl a site, scrape/fetch a URL to clean markdown, extract structured data
  from a page, or do a deep web search beyond the built-in tools. Works on
  Claude Code Web (calls an HTTP scraping API over curl — no MCP required).
---

# web-crawl

Augments web research with crawl / scrape / search via an HTTP scraping backend.
This skill exists because **Claude Code Web cannot load MCP connectors** — so it
talks to the backend over plain `curl`, which *does* work there.

## When to use
- "Scrape <url>" / "fetch <url> as markdown" → `scrape`
- "Crawl <site>" / "get all the docs pages under <url>" → `crawl`
- "Search the web for …" (deeper than built-in WebSearch) → `search`

## Configuration
The script needs `CRAWL_API_URL` (and `CRAWL_API_KEY` if the backend requires auth).

**On Claude Code Web**, exported env vars do **not** persist between Bash calls, so
create a `.env` in this folder — `crawl.sh` auto-loads it:

```bash
cp .env.example .env   # then edit .env with your URL + key
```

**On local CLI/Desktop** you can instead export them, or pass inline per call:

```bash
CRAWL_API_URL=https://api.firecrawl.dev CRAWL_API_KEY=fc-... scripts/crawl.sh scrape https://example.com
```

The script auto-detects Firecrawl-style vs. this-repo's-service-style endpoints
from `CRAWL_API_URL`, so the *same skill* works against either backend.

## Usage
Run the helper script with a subcommand:

```bash
scripts/crawl.sh scrape  "https://example.com/page"
scripts/crawl.sh crawl   "https://docs.example.com" 25      # limit = max pages
scripts/crawl.sh search  "best vector database 2026"
```

It prints clean markdown / JSON to stdout. Feed that back into your reasoning.

## Notes
- For login-gated or heavily-interactive (SPA) pages, prefer the local Playwright
  MCP in Claude Code CLI/Desktop (Stage 1) — `curl`-based scraping can't click or
  log in.
- Be a good citizen: respect robots.txt and rate limits; the backend enforces a
  page cap on `crawl`.
