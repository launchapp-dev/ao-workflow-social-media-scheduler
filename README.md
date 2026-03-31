# Social Media Content Scheduler

Automates the full social media content lifecycle: research trending topics, plan a 7-day content calendar, draft platform-native copy for Twitter/LinkedIn/Instagram, create visual specs, review against brand voice, schedule for optimal engagement, and generate weekly analytics reports — all on autopilot.

---

## Workflow Diagram

```
WEEKLY-CONTENT (Mondays, 9am)
══════════════════════════════════════════════════════════════

  load-brand-config ──► research-trends ──► plan-calendar
  (command: validate      (strategist:         (strategist:
   & normalize config)     scrape trends,       7-day calendar
                           RSS feeds,           with content mix)
                           competitors)
                                                      │
                                                      ▼
                                               draft-posts
                                               (copywriter:
                                                platform-native
                                                copy for all slots)
                                                      │
                                                      ▼
                                               create-visuals
                                               (visual-director:
                                                image prompts,
                                                alt text, specs)
                                                      │
                                                      ▼
                                           ┌── review-content ──┐
                                           │   (analyst:         │
                                           │    brand voice +    │ revise (max 2x)
                                           │    compliance check)│
                                           │         │ approve   └──► draft-posts
                                           │         │ kill ──► end
                                           └─────────┘
                                                      │ approve
                                                      ▼
                                               schedule-posts
                                               (scheduler:
                                                optimal timestamps
                                                from history data)
                                                      │
                                                      ▼
                                          generate-content-pack
                                          (command: compile MD+JSON
                                           deliverables, archive)


WEEKLY-ANALYTICS (Mondays, 7am — runs before content generation)
══════════════════════════════════════════════════════════════

  collect-metrics ──► analyze-performance ──► generate-analytics-report
  (analyst:              (analyst:                (analyst:
   Playwright scrape      sequential-thinking      executive MD report
   engagement data)       for insights)            with recommendations)


SINGLE-POST (on-demand via queue)
══════════════════════════════════════════════════════════════

  draft-single ──► review-single ──► [done]
  (copywriter)     (analyst:          │ revise (max 1x)
                    approve/revise)   └──► draft-single
```

---

## Quick Start

```bash
cd examples/social-media-scheduler

# Edit brand config first
nano config/brand-config.yaml   # Set your brand name, platforms, voice
nano config/topics.yaml          # Set your content pillars and hashtags

# Start the daemon (runs weekly-content every Monday at 9am,
# weekly-analytics every Monday at 7am)
ao daemon start

# Or trigger manually
ao queue enqueue \
  --title "Q2 Week 1 Content" \
  --description "Generate content calendar for April 7-13" \
  --workflow-ref weekly-content

# Quick single post
ao queue enqueue \
  --title "Product launch announcement" \
  --description "Platform: LinkedIn. Topic: Announcing TechForge v2.0 with AI-powered CI/CD automation. Urgency: today." \
  --workflow-ref single-post

# Watch progress
ao daemon stream --pretty
```

---

## Agents

| Agent | Model | Role |
|---|---|---|
| **strategist** | claude-opus-4-6 | Researches trends via Playwright + fetch MCP, plans 7-day content calendar using sequential-thinking |
| **copywriter** | claude-sonnet-4-6 | Drafts platform-native copy for Twitter (≤280 chars), LinkedIn (hook + body), Instagram (storytelling) |
| **visual-director** | claude-haiku-4-5 | Creates image generation prompts, stock photo direction, carousel outlines, and alt text |
| **scheduler** | claude-haiku-4-5 | Assigns optimal timestamps using historical engagement data and platform peak windows |
| **analyst** | claude-sonnet-4-6 | Reviews brand voice compliance (approve/revise/kill), scrapes metrics, generates analytics reports |

---

## AO Features Demonstrated

| Feature | Where |
|---|---|
| **Playwright MCP** | `strategist` scrapes trending topics + competitor profiles; `analyst` scrapes engagement metrics |
| **Fetch MCP** | `strategist` pulls RSS feeds and industry news |
| **Sequential-thinking MCP** | `strategist` reasons through content strategy; `analyst` structures performance analysis |
| **Filesystem MCP** | All agents read/write content, data, and output files |
| **Command phases** | `load-brand-config` validates config; `generate-content-pack` compiles deliverables and archives history |
| **Decision contracts** | `review-content` (approve/revise/kill); `review-single` (approve/revise) |
| **Phase routing + rework loops** | Posts failing brand voice check route back to `draft-posts` (max 2 attempts) |
| **Scheduled workflows** | `weekly-analytics` Mon 7am, `weekly-content` Mon 9am |
| **Multi-agent pipeline** | 5 specialized agents with distinct roles and models |
| **Multi-model routing** | Opus for strategy (complex reasoning), Sonnet for writing/analysis, Haiku for fast tasks |
| **Output contracts** | Structured JSON at every agent phase for downstream consumption |
| **Multiple workflows** | `weekly-content`, `weekly-analytics`, `single-post` |

---

## Requirements

### No API Keys Required (base workflow)
The core pipeline uses only MCP servers that need no API keys:
- `@modelcontextprotocol/server-filesystem` — file read/write
- `mcp-fetch-server` — web content fetching
- `@modelcontextprotocol/server-sequential-thinking` — structured reasoning
- `@playwright/mcp` — browser automation for scraping

### Tools
- Node.js 18+ (for npx and MCP servers)
- Python 3 (for shell scripts)
- `ao` daemon

### Configuration
Edit these files before first run:
- `config/brand-config.yaml` — brand name, voice, platforms, competitors, timezone
- `config/topics.yaml` — content pillars and hashtag groups
- `config/platforms.yaml` — posting constraints and best times (defaults are standard industry values)

---

## Output Files

| File | Description |
|---|---|
| `output/content-packs/week-YYYY-MM-DD.md` | Human-readable weekly content calendar — all posts, visuals, timing |
| `output/content-packs/week-YYYY-MM-DD.json` | Machine-readable content pack for scheduling tool integration |
| `output/reports/analytics-YYYY-MM-DD.md` | Weekly performance report with platform breakdown and recommendations |
| `output/quick-posts/{timestamp}-{platform}.json` | On-demand single-post drafts |

---

## Directory Structure

```
examples/social-media-scheduler/
├── .ao/workflows/
│   ├── agents.yaml          # 5 agents: strategist, copywriter, visual-director, scheduler, analyst
│   ├── phases.yaml          # 12 phases across 3 workflows
│   ├── workflows.yaml       # weekly-content, weekly-analytics, single-post
│   ├── mcp-servers.yaml     # filesystem, fetch, sequential-thinking, playwright
│   └── schedules.yaml       # Monday 7am analytics, Monday 9am content
├── config/
│   ├── brand-config.yaml    # Brand voice, platforms, content mix (EDIT THIS)
│   ├── topics.yaml          # Content pillars and hashtags (EDIT THIS)
│   └── platforms.yaml       # Per-platform constraints and optimal times
├── scripts/
│   ├── load-config.sh       # Validates config, creates directory structure
│   └── generate-content-pack.sh  # Compiles deliverables, archives history
├── data/
│   ├── active-week/         # Working data for current content cycle
│   │   ├── drafts/          # {post-id}.json — individual post drafts
│   │   └── visuals/         # {post-id}.json — visual specs and prompts
│   ├── analytics/           # week-{date}-raw.json, week-{date}-analysis.json
│   └── history/             # Archived weekly content (8-week rolling window)
├── output/
│   ├── content-packs/       # Compiled weekly content calendars (.md + .json)
│   ├── reports/             # Weekly analytics reports
│   └── quick-posts/         # On-demand single-post outputs
├── CLAUDE.md
└── README.md
```
