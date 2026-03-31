#!/usr/bin/env bash
# generate-content-pack.sh — Compile approved posts, visuals, and schedule into deliverables.
# Reads all files from data/active-week/ and produces:
#   output/content-packs/week-{YYYY-MM-DD}.md   — human-readable content calendar
#   output/content-packs/week-{YYYY-MM-DD}.json  — machine-readable structured data
# Then archives data/active-week/ to data/history/{YYYY-MM-DD}/ and prunes history > 8 weeks.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT"

echo "==> Generating content pack..."

# Determine week date from config.json
if [[ ! -f "data/active-week/config.json" ]]; then
  echo "ERROR: data/active-week/config.json not found. Run load-config.sh first." >&2
  exit 1
fi

WEEK_DATE=$(python3 -c "import json; d=json.load(open('data/active-week/config.json')); print(d.get('week_start', 'unknown'))")
echo "    Week: $WEEK_DATE"

MD_OUTPUT="output/content-packs/week-${WEEK_DATE}.md"
JSON_OUTPUT="output/content-packs/week-${WEEK_DATE}.json"

# Compile content pack using Python
python3 - <<PYEOF
import json
import os
import glob
from datetime import datetime

week_date = "$WEEK_DATE"
drafts_dir = "data/active-week/drafts"
visuals_dir = "data/active-week/visuals"
schedule_file = "data/active-week/schedule.json"

# Load schedule
schedule = {}
if os.path.exists(schedule_file):
    with open(schedule_file) as f:
        schedule_data = json.load(f)
    for day in schedule_data.get("schedule_by_day", []):
        for post in day.get("posts", []):
            schedule[post["post_id"]] = post

# Load all drafts
drafts = {}
for fpath in sorted(glob.glob(f"{drafts_dir}/*.json")):
    with open(fpath) as f:
        draft = json.load(f)
    drafts[draft["id"]] = draft

# Load all visuals
visuals = {}
for fpath in sorted(glob.glob(f"{visuals_dir}/*.json")):
    with open(fpath) as f:
        visual = json.load(f)
    visuals[visual.get("post_id", "")] = visual

# Build full pack
posts = []
for post_id, draft in drafts.items():
    entry = {
        "id": post_id,
        "platform": draft.get("platform"),
        "content_type": draft.get("content_type"),
        "copy": draft.get("copy"),
        "hashtags": draft.get("hashtags", []),
        "cta": draft.get("cta"),
        "char_count": draft.get("char_count"),
        "visual": visuals.get(post_id, {}),
        "schedule": schedule.get(post_id, {}),
    }
    posts.append(entry)

# Sort by scheduled_at if available
def sort_key(p):
    return p["schedule"].get("scheduled_at", "9999")
posts.sort(key=sort_key)

# Write JSON output
pack = {
    "week": week_date,
    "generated_at": datetime.utcnow().isoformat() + "Z",
    "total_posts": len(posts),
    "posts": posts
}
os.makedirs("output/content-packs", exist_ok=True)
with open("$JSON_OUTPUT", "w") as f:
    json.dump(pack, f, indent=2)
print(f"    JSON pack written: $JSON_OUTPUT")

# Write Markdown output
lines = [
    f"# Content Pack — Week of {week_date}",
    f"",
    f"Generated: {datetime.utcnow().strftime('%Y-%m-%d %H:%M UTC')}  ",
    f"Total posts: {len(posts)}",
    f"",
    "---",
    ""
]

current_date = None
for post in posts:
    sched = post.get("schedule", {})
    post_date = sched.get("scheduled_at", "")[:10] if sched.get("scheduled_at") else "Unscheduled"
    if post_date != current_date:
        current_date = post_date
        lines.append(f"## {post_date}")
        lines.append("")

    platform_emoji = {"twitter": "🐦", "linkedin": "💼", "instagram": "📸"}.get(post["platform"], "📱")
    local_time = sched.get("local_time", "TBD")
    lines.append(f"### {platform_emoji} {post['platform'].title()} — {local_time}")
    lines.append(f"**Type:** {post.get('content_type', 'N/A')}  |  **ID:** `{post['id']}`")
    lines.append("")
    lines.append(f"**Copy:**")
    lines.append(f"> {post.get('copy', '').replace(chr(10), chr(10)+'>') }")
    lines.append("")
    if post.get("hashtags"):
        lines.append(f"**Hashtags:** {' '.join(post['hashtags'])}")
    if post.get("cta"):
        lines.append(f"**CTA:** {post['cta']}")
    visual = post.get("visual", {})
    if visual.get("visual_type") and visual["visual_type"] != "none":
        lines.append(f"**Visual:** [{visual['visual_type']}] {str(visual.get('prompt_or_direction', ''))[:120]}")
        if visual.get("alt_text"):
            lines.append(f"**Alt text:** {visual['alt_text']}")
    if sched.get("reasoning"):
        lines.append(f"**Timing note:** {sched['reasoning']}")
    lines.append("")
    lines.append("---")
    lines.append("")

with open("$MD_OUTPUT", "w") as f:
    f.write("\n".join(lines))
print(f"    Markdown pack written: $MD_OUTPUT")
PYEOF

# Archive active week to history
HISTORY_DIR="data/history/${WEEK_DATE}"
mkdir -p "$HISTORY_DIR"
cp -r data/active-week/. "$HISTORY_DIR/"
echo "    Archived active-week to $HISTORY_DIR"

# Prune history older than 8 weeks (keep most recent 8 directories)
HISTORY_COUNT=$(ls -1d data/history/*/ 2>/dev/null | wc -l | tr -d ' ')
if [[ "$HISTORY_COUNT" -gt 8 ]]; then
  DIRS_TO_PRUNE=$(ls -1d data/history/*/ | sort | head -n $((HISTORY_COUNT - 8)))
  for dir in $DIRS_TO_PRUNE; do
    rm -rf "$dir"
    echo "    Pruned old history: $dir"
  done
fi

echo "==> Content pack generated successfully."
echo "    Markdown: $MD_OUTPUT"
echo "    JSON:     $JSON_OUTPUT"
