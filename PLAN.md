# Social Media Content Scheduler — Build Plan

## Overview

Multi-platform social media content pipeline that generates weekly content calendars based on
brand voice and trending topics, drafts platform-optimized posts (Twitter/LinkedIn/Instagram),
creates image prompts, determines optimal posting times from engagement data, and produces
weekly analytics reports. Uses Playwright MCP to scrape trending topics and competitor feeds,
fetch MCP for RSS/API data, filesystem for all content storage, and sequential-thinking for
strategic planning.

---

## Agents (5)

| Agent | Model | Role |
|---|---|---|
| **strategist** | claude-opus-4-6 | Plans weekly content calendar, analyzes trends, sets content themes and goals |
| **copywriter** | claude-sonnet-4-6 | Drafts platform-specific post copy, hashtags, CTAs — adapts tone per platform |
| **visual-director** | claude-haiku-4-5 | Creates image prompts, alt text, and visual direction for each post |
| **scheduler** | claude-haiku-4-5 | Determines optimal posting times based on historical engagement data |
| **analyst** | claude-sonnet-4-6 | Reviews post quality against brand voice, tracks performance, generates reports |

### MCP Servers Used by Agents

- **filesystem** (`@modelcontextprotocol/server-filesystem`) — all agents read/write content and data files
- **fetch** (`@modelcontextprotocol/server-fetch`) — strategist fetches RSS feeds, trending topics, competitor blogs
- **sequential-thinking** (`@modelcontextprotocol/server-sequential-thinking`) — strategist uses for content calendar reasoning, analyst for report synthesis
- **playwright** (`@playwright/mcp --headless`) — strategist scrapes competitor social profiles and trending topics pages

---

## Workflows (3)

### 1. `weekly-content` (primary — scheduled weekly)

Full content generation cycle: research trends → plan calendar → draft posts → create visuals → review → schedule.

**Phases:**

1. **load-brand-config** (command)
   - Script: `scripts/load-config.sh`
   - Reads `config/brand-config.yaml` for brand voice, target platforms, topics, competitor accounts, content mix ratios
   - Validates required fields
   - Writes normalized config to `data/active-week/config.json`

2. **research-trends** (agent: strategist)
   - Use Playwright MCP to scrape trending topics on Twitter/X (trending page), LinkedIn (news), and industry-specific sources
   - Use fetch MCP to pull RSS feeds from configured industry blogs
   - Read previous week's analytics from `data/history/` if available
   - Identify top 10 trending topics relevant to brand's niche
   - Save to `data/active-week/trends.json`
   - Output contract: `trending_topics[]`, `industry_news[]`, `competitor_highlights[]`

3. **plan-calendar** (agent: strategist)
   - Use sequential-thinking MCP to reason through content strategy
   - Read brand config, trends, and historical performance data
   - Generate 7-day content calendar with:
     - 3-5 posts per day across platforms
     - Content mix: educational (30%), promotional (20%), engagement (25%), curated (15%), behind-scenes (10%)
     - Each post slot: platform, content type, topic, key message, target audience segment
     - Tie posts to trending topics where relevant
   - Save calendar to `data/active-week/calendar.json`
   - Output contract: `total_posts`, `posts_per_platform{}`, `content_mix_breakdown{}`

4. **draft-posts** (agent: copywriter)
   - Read calendar and brand config
   - For each post in the calendar, draft platform-optimized copy:
     - **Twitter/X**: ≤280 chars, punchy, hashtags (max 3), thread format for long-form
     - **LinkedIn**: Professional tone, 1300 chars max, hook in first line, relevant hashtags (max 5)
     - **Instagram**: Caption with line breaks, storytelling, hashtags (up to 15), emoji usage per brand guide
   - Include CTA appropriate to content type
   - Save each post to `data/active-week/drafts/{day}-{platform}-{slot}.json`
   - Output contract: `posts_drafted`, `by_platform{}`, `avg_char_count_per_platform{}`

5. **create-visuals** (agent: visual-director)
   - Read each drafted post
   - For Instagram posts: create detailed image prompt (DALL-E / Midjourney style) with brand colors, style guide adherence
   - For LinkedIn posts: suggest image direction (stock photo keywords, infographic outline, or carousel layout)
   - For Twitter: suggest image only when it adds value (data viz, quote card)
   - Write alt text for accessibility
   - Save visual specs to `data/active-week/visuals/{day}-{platform}-{slot}.json`
   - Output contract: `visuals_created`, `by_type{}` (image_prompt, stock_suggestion, carousel, none)

6. **review-content** (agent: analyst)
   - Decision contract: `verdict` (approve | revise | kill), `reasoning`, `brand_voice_score`, `issues[]`
   - Read ALL drafted posts and visual specs
   - Check each post against:
     - Brand voice consistency (tone, vocabulary, values)
     - Platform best practices (char limits, hashtag counts, formatting)
     - Content calendar balance (mix ratios, topic diversity)
     - No sensitive topics, compliance issues, or off-brand messaging
   - Score overall batch 0-100 on brand alignment
   - **Routing:**
     - `approve` → schedule-posts (brand_voice_score ≥ 75, no critical issues)
     - `revise` → draft-posts (rework loop, max 2 attempts — specific revision notes provided)
     - `kill` → end (fundamental strategy issues — logs reasoning)

7. **schedule-posts** (agent: scheduler)
   - Read approved posts and historical engagement data from `data/history/`
   - Determine optimal posting time for each post based on:
     - Platform-specific peak engagement windows
     - Historical best-performing time slots (from analytics)
     - Avoid posting conflicts (no two posts within 2 hours on same platform)
     - Time zone configuration from brand config
   - Generate final schedule with exact timestamps
   - Save to `data/active-week/schedule.json`
   - Output contract: `posts_scheduled`, `schedule_by_day[]`, `earliest_post`, `latest_post`

8. **generate-content-pack** (command)
   - Script: `scripts/generate-content-pack.sh`
   - Compile all approved posts, visual specs, and schedule into a single deliverable:
     - `output/content-packs/week-{YYYY-MM-DD}.md` — human-readable content calendar
     - `output/content-packs/week-{YYYY-MM-DD}.json` — machine-readable for API integrations
   - Archive current week data to `data/history/{YYYY-MM-DD}/`

### 2. `weekly-analytics` (scheduled — weekly, runs before content generation)

Performance review of previous week's content.

**Phases:**

1. **collect-metrics** (agent: analyst)
   - Read previous week's scheduled posts from `data/history/`
   - Use Playwright MCP to scrape engagement metrics from public social profiles (likes, comments, shares, impressions where visible)
   - Use fetch MCP to pull any configured analytics endpoints
   - Save raw metrics to `data/analytics/week-{YYYY-MM-DD}-raw.json`
   - Output contract: `posts_tracked`, `metrics_collected`, `platforms_checked[]`

2. **analyze-performance** (agent: analyst)
   - Use sequential-thinking MCP for structured analysis
   - Calculate per-post and aggregate metrics:
     - Engagement rate by platform
     - Best/worst performing posts with analysis of why
     - Content type performance (educational vs promotional vs engagement)
     - Optimal posting time validation
     - Trend correlation (did trending topic posts outperform?)
   - Generate insights and recommendations for next week
   - Save to `data/analytics/week-{YYYY-MM-DD}-analysis.json`

3. **generate-analytics-report** (agent: analyst)
   - Compile analysis into weekly report:
     - `output/reports/analytics-{YYYY-MM-DD}.md` — executive summary with charts-as-tables
     - Key metrics: total reach, engagement rate, follower growth, top post
     - Week-over-week comparisons
     - Actionable recommendations for content strategy adjustments
   - Capabilities: writes_files, requires_commit

### 3. `single-post` (on-demand)

Quick single-post creation for time-sensitive content.

**Phases:**

1. **draft-single** (agent: copywriter)
   - Read task description for topic, platform, and urgency
   - Draft post copy optimized for specified platform
   - Create visual direction if applicable
   - Write to `output/quick-posts/{timestamp}-{platform}.json`

2. **review-single** (agent: analyst)
   - Decision contract: `verdict` (approve | revise), `reasoning`, `brand_voice_score`
   - Quick brand voice and compliance check
   - **Routing:**
     - `approve` → end (post is ready)
     - `revise` → draft-single (rework, max 1 attempt)

---

## Data Model

### Config Files (static — user-configured)

| File | Content |
|---|---|
| `config/brand-config.yaml` | Brand voice, tone, values, platforms, content mix ratios, competitor accounts, time zone |
| `config/topics.yaml` | Core topics/pillars, hashtag groups per topic, seasonal themes |
| `config/platforms.yaml` | Per-platform settings: char limits, hashtag limits, posting frequency, best practices |

### Data Files (mutable — written by agents/scripts)

| File | Content | Writers |
|---|---|---|
| `data/active-week/config.json` | Normalized brand config for current run | load-config.sh |
| `data/active-week/trends.json` | Trending topics and industry news | strategist |
| `data/active-week/calendar.json` | 7-day content calendar | strategist |
| `data/active-week/drafts/{day}-{platform}-{slot}.json` | Individual post drafts | copywriter |
| `data/active-week/visuals/{day}-{platform}-{slot}.json` | Visual specs and image prompts | visual-director |
| `data/active-week/schedule.json` | Final schedule with timestamps | scheduler |
| `data/analytics/week-{date}-raw.json` | Raw engagement metrics | analyst |
| `data/analytics/week-{date}-analysis.json` | Performance analysis and insights | analyst |
| `data/history/{date}/` | Archived weekly content + metrics | generate-content-pack.sh |

### Output Files (generated artifacts)

| File | Content |
|---|---|
| `output/content-packs/week-{YYYY-MM-DD}.md` | Human-readable weekly content calendar with all posts, visuals, schedule |
| `output/content-packs/week-{YYYY-MM-DD}.json` | Machine-readable content pack for scheduling tool integration |
| `output/reports/analytics-{YYYY-MM-DD}.md` | Weekly performance analytics report |
| `output/quick-posts/{timestamp}-{platform}.json` | On-demand single-post drafts |

---

## Command Phase Scripts (2)

### `scripts/load-config.sh`
- Read `config/brand-config.yaml`
- Validate required fields: `brand_name`, `platforms[]`, `voice.tone`, `voice.values[]`
- Merge with `config/topics.yaml` and `config/platforms.yaml`
- Create `data/active-week/` directory structure
- Write normalized config to `data/active-week/config.json`
- Exit 1 if config is invalid

### `scripts/generate-content-pack.sh`
- Read all files from `data/active-week/` (drafts, visuals, schedule)
- Compile into `output/content-packs/week-{YYYY-MM-DD}.md` with formatted calendar view
- Generate `output/content-packs/week-{YYYY-MM-DD}.json` with structured data
- Archive `data/active-week/` to `data/history/{YYYY-MM-DD}/`
- Maintain rolling 8-week history (prune older)

---

## Schedules

| Schedule | Cron | Workflow |
|---|---|---|
| `weekly-analytics` | `0 7 * * 1` (Monday 7am) | weekly-analytics |
| `weekly-content` | `0 9 * * 1` (Monday 9am) | weekly-content |

(`single-post` is triggered on-demand via queue)

---

## AO Features Demonstrated

1. **Playwright MCP (real web scraping)** — strategist scrapes trending topics and competitor social feeds; analyst scrapes engagement metrics
2. **Fetch MCP** — strategist pulls RSS feeds and industry news; analyst fetches analytics endpoints
3. **Sequential-thinking MCP** — strategist uses for content calendar strategy; analyst for performance synthesis
4. **Filesystem MCP** — all agents read/write content, data, and output files
5. **Command phases with shell scripts** — config validation, content pack compilation, history archival
6. **Multi-agent pipeline** — 5 specialized agents (strategist, copywriter, visual-director, scheduler, analyst)
7. **Decision contracts** — review-content (approve/revise/kill), review-single (approve/revise)
8. **Phase routing with rework loops** — posts that fail brand voice check get sent back to copywriter (max 2 attempts)
9. **Scheduled automation** — weekly analytics + weekly content generation on Monday mornings
10. **Multi-model routing** — Opus for strategy (creative/complex), Sonnet for writing/analysis, Haiku for visual specs/scheduling (fast)
11. **Output contracts** — structured outputs at every phase for downstream consumption
12. **Multiple workflows** — weekly-content (primary), weekly-analytics (performance), single-post (on-demand)

---

## Sample Data

### Sample Brand Config (`config/brand-config.yaml`)
```yaml
brand:
  name: "TechForge Solutions"
  industry: "B2B SaaS"
  tagline: "Build faster, ship smarter"

voice:
  tone: "professional yet approachable"
  values:
    - innovation
    - developer-first
    - transparency
  personality: "Knowledgeable friend who happens to be a tech expert"
  avoid:
    - jargon without explanation
    - aggressive sales language
    - controversial political topics

platforms:
  twitter:
    handle: "@techforge"
    posts_per_day: 3
    content_types: [tips, threads, engagement, news]
  linkedin:
    page: "techforge-solutions"
    posts_per_day: 2
    content_types: [thought-leadership, case-studies, culture, news]
  instagram:
    handle: "@techforge"
    posts_per_day: 1
    content_types: [behind-scenes, infographics, quotes, product]

content_mix:
  educational: 0.30
  promotional: 0.20
  engagement: 0.25
  curated: 0.15
  behind_scenes: 0.10

competitors:
  - handle: "@competitor_a"
    platform: twitter
  - handle: "@competitor_b"
    platform: linkedin
  - page: "competitor-c"
    platform: instagram

timezone: "America/New_York"
```

### Sample Topics Config (`config/topics.yaml`)
```yaml
pillars:
  - name: "Developer Productivity"
    hashtags: ["#DevProductivity", "#DeveloperTools", "#CodingTips"]
    keywords: ["automation", "CI/CD", "workflow", "efficiency"]
  - name: "Product Updates"
    hashtags: ["#TechForge", "#ProductUpdate", "#NewFeature"]
    keywords: ["release", "feature", "improvement", "roadmap"]
  - name: "Industry Trends"
    hashtags: ["#TechTrends", "#SaaS", "#B2B"]
    keywords: ["AI", "cloud", "DevOps", "open-source"]
  - name: "Team & Culture"
    hashtags: ["#TechCulture", "#TeamWork", "#StartupLife"]
    keywords: ["team", "hiring", "culture", "remote"]

seasonal:
  - month: 1
    themes: ["New Year goals", "Annual planning", "Tech predictions"]
  - month: 3
    themes: ["Developer conferences", "Q1 wrap-up"]
  - month: 6
    themes: ["Mid-year review", "Summer hackathons"]
  - month: 9
    themes: ["Back to school", "Fall conference season"]
  - month: 12
    themes: ["Year in review", "Holiday content", "2027 predictions"]
```

### Sample Platform Config (`config/platforms.yaml`)
```yaml
twitter:
  char_limit: 280
  thread_max: 10
  hashtag_limit: 3
  image_sizes:
    single: "1200x675"
    card: "800x418"
  best_times_utc: ["13:00", "15:00", "17:00"]
  min_gap_hours: 2

linkedin:
  char_limit: 3000
  first_line_limit: 150
  hashtag_limit: 5
  image_sizes:
    post: "1200x627"
    carousel: "1080x1080"
  best_times_utc: ["12:00", "14:00"]
  min_gap_hours: 4

instagram:
  caption_limit: 2200
  hashtag_limit: 15
  image_sizes:
    feed: "1080x1080"
    story: "1080x1920"
    reel_cover: "1080x1920"
  best_times_utc: ["11:00", "14:00", "19:00"]
  min_gap_hours: 3
```

---

## Directory Structure

```
examples/social-media-scheduler/
├── .ao/workflows/
│   ├── agents.yaml
│   ├── phases.yaml
│   ├── workflows.yaml
│   ├── mcp-servers.yaml
│   └── schedules.yaml
├── config/
│   ├── brand-config.yaml
│   ├── topics.yaml
│   └── platforms.yaml
├── scripts/
│   ├── load-config.sh
│   └── generate-content-pack.sh
├── data/
│   ├── active-week/
│   │   ├── drafts/
│   │   └── visuals/
│   ├── analytics/
│   └── history/
├── output/
│   ├── content-packs/
│   ├── reports/
│   └── quick-posts/
├── CLAUDE.md
└── README.md
```
