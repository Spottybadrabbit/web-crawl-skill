# web-crawl — a Claude skill for crawl / scrape / search

A [Claude Code Skill](https://code.claude.com/docs/en/skills) that gives Claude
web **crawl**, **scrape-to-markdown**, and **search** during research — over plain
`curl`, so it **works in Claude Code Web** (where MCP connectors aren't available)
as well as the local CLI and Desktop.

It auto-detects its backend from `CRAWL_API_URL`, so the *same skill* works against
[Firecrawl](https://firecrawl.dev) today or your own self-hosted scraping service
later — no edits.

## Install

**Via the [skills.sh](https://www.skills.sh) CLI:**
```bash
npx skills add Spottybadrabbit/web-crawl-skill
```

**Manually (Claude Code CLI/Desktop):**
```bash
git clone https://github.com/Spottybadrabbit/web-crawl-skill ~/.claude/skills/web-crawl
```

**For Claude Code Web:** commit this skill into your repo at
`.claude/skills/web-crawl/` — it syncs into the web session and loads at startup.

## Configure

The skill needs a backend URL (and a key if the backend requires auth):

```bash
cp .env.example .env     # then edit — crawl.sh auto-loads it
```

```dotenv
CRAWL_API_URL=https://api.firecrawl.dev   # or your self-hosted service
CRAWL_API_KEY=fc-...                      # from firecrawl.dev/app/api-keys
```

> On Claude Code Web, exported env vars don't persist between Bash calls, so the
> `.env` file is the reliable way to configure it. **Never commit a real key** —
> `.env` is gitignored.

## Use

In a session, just ask Claude to "scrape <url>", "crawl <site>", or "search the web
for …" — the skill triggers and runs:

```bash
scripts/crawl.sh scrape  "https://example.com/page"
scripts/crawl.sh crawl   "https://docs.example.com" 25   # limit = max pages
scripts/crawl.sh search  "best vector database 2026"
```

Requires `jq` and `curl` (both present in Claude's environments).

## Notes

- For login-gated or heavily-interactive (SPA) pages, pair this with a local
  browser MCP such as Microsoft's [`@playwright/mcp`](https://github.com/microsoft/playwright-mcp)
  in the Claude Code CLI — `curl`-based scraping can't click or log in.
- Respect robots.txt and rate limits; `crawl` enforces a page cap.

## License

[Apache-2.0](LICENSE).
