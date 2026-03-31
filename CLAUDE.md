# Social Media Content Scheduler — Agent Context

This repo is an AO workflow that automates multi-platform social media content production
for a B2B SaaS brand. All content flows through 5 specialized agents.

## What This Repo Does

Generates weekly content calendars, drafts platform-optimized posts for Twitter/LinkedIn/Instagram,
creates visual specs and image prompts, schedules posts for optimal engagement, and produces
weekly analytics reports. Runs fully on autopilot via cron (Monday mornings).

## Three Workflows

1. **weekly-content** — Full cycle: research → plan → draft → visuals → review → schedule → package
2. **weekly-analytics** — Scrape metrics → analyze performance → generate report
3. **single-post** — Quick single-post creation for time-sensitive content

## Brand Voice (TechForge Solutions)

**Tone:** Professional yet approachable — like a knowledgeable friend who happens to be a tech expert.
**Values:** Innovation, developer-first, transparency.
**Avoid:** Jargon without explanation, aggressive sales language, controversial political topics,
superlatives without evidence, passive voice.

## File Conventions

- Active working data lives in `data/active-week/` — wiped/archived at end of each cycle.
- Drafts: `data/active-week/drafts/{post-id}.json` — e.g., `mon-tw-1.json` (Monday, Twitter, slot 1)
- Visuals: `data/active-week/visuals/{post-id}.json` — matches draft filename
- History: `data/history/{YYYY-MM-DD}/` — archived after each cycle, kept for 8 weeks
- Outputs: `output/content-packs/week-{date}.md` and `.json`, `output/reports/analytics-{date}.md`

## Post ID Convention

Format: `{day3}-{platform2}-{slot}` where:
- day3: mon, tue, wed, thu, fri, sat, sun
- platform2: tw (Twitter), li (LinkedIn), ig (Instagram)
- slot: 1, 2, 3 (posting order that day)

Examples: `mon-tw-1`, `wed-li-2`, `fri-ig-1`

## Platform Constraints

| Platform | Char Limit | Hashtags | Min Gap |
|---|---|---|---|
| Twitter/X | 280 | ≤3 | 2 hours |
| LinkedIn | 3000 (first 150 visible) | ≤5 | 4 hours |
| Instagram | 2200 caption | ≤15 | 3 hours |

## Content Mix Targets

| Type | Target |
|---|---|
| Educational | 30% |
| Engagement | 25% |
| Promotional | 20% |
| Curated | 15% |
| Behind-the-scenes | 10% |

## Data Flow

```
config/ ──► load-brand-config ──► data/active-week/config.json
                                          │
                                          ▼
                              research-trends ──► data/active-week/trends.json
                                          │
                                          ▼
                              plan-calendar ──► data/active-week/calendar.json
                                          │
                                          ▼
                              draft-posts ──► data/active-week/drafts/*.json
                                          │
                                          ▼
                              create-visuals ──► data/active-week/visuals/*.json
                                          │
                                          ▼
                              review-content ──► verdict: approve | revise | kill
                                          │ approve
                                          ▼
                              schedule-posts ──► data/active-week/schedule.json
                                          │
                                          ▼
                          generate-content-pack ──► output/content-packs/week-*.md+json
                                                    data/history/{date}/ (archive)
```

## Analytics Data Flow

```
data/history/{date}/ ──► collect-metrics ──► data/analytics/week-{date}-raw.json
                                    │
                                    ▼
                        analyze-performance ──► data/analytics/week-{date}-analysis.json
                                    │
                                    ▼
                       generate-analytics-report ──► output/reports/analytics-{date}.md
```

## MCP Servers

| Server | Used By | Purpose |
|---|---|---|
| filesystem | all agents | Read config, write drafts, visuals, schedule, reports |
| fetch | strategist | RSS feeds, industry news, web content |
| sequential-thinking | strategist, analyst | Content strategy reasoning, performance analysis |
| playwright | strategist, analyst | Scrape trending topics, competitor profiles, engagement metrics |

## Review Decision Logic

**review-content** (full batch):
- `approve` → brand_voice_score ≥ 75 AND no critical issues → proceed to schedule-posts
- `revise` → score 50-74 OR moderate issues → back to draft-posts (max 2 attempts)
- `kill` → score < 50 OR multiple critical issues → workflow ends

**review-single** (single post):
- `approve` → brand_voice_score ≥ 70 AND no compliance issues → done
- `revise` → back to draft-single (max 1 attempt)

## Notes for Agents

- Always read `data/active-week/config.json` first — it contains the normalized brand config
  plus raw YAML from all three config files.
- When historical analytics are available in `data/history/`, use them to improve decisions.
- Playwright scraping should be resilient — platforms change their layouts. Try multiple selectors
  and gracefully handle cases where metrics are not publicly visible.
- All timestamps in JSON outputs must be ISO 8601 UTC format.
- Post IDs must be consistent across drafts, visuals, and schedule files.
