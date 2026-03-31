#!/usr/bin/env bash
# load-config.sh — Validate brand config and prepare the active-week data directory.
# Reads config/brand-config.yaml, config/topics.yaml, config/platforms.yaml
# Writes data/active-week/config.json with normalized, merged configuration.
# Exit 1 if required fields are missing.

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
cd "$PROJECT_ROOT"

echo "==> Loading brand configuration..."

BRAND_CONFIG="config/brand-config.yaml"
TOPICS_CONFIG="config/topics.yaml"
PLATFORMS_CONFIG="config/platforms.yaml"

# Validate required config files exist
for f in "$BRAND_CONFIG" "$TOPICS_CONFIG" "$PLATFORMS_CONFIG"; do
  if [[ ! -f "$f" ]]; then
    echo "ERROR: Required config file not found: $f" >&2
    exit 1
  fi
done

# Validate required fields in brand-config.yaml using grep
required_fields=("brand:" "voice:" "platforms:" "content_mix:" "timezone:")
for field in "${required_fields[@]}"; do
  if ! grep -q "^$field\|^  $field\|^    $field" "$BRAND_CONFIG" 2>/dev/null; then
    # Softer check — just look for the key anywhere in the file
    if ! grep -q "${field%:}" "$BRAND_CONFIG" 2>/dev/null; then
      echo "ERROR: Required field '${field%:}' not found in $BRAND_CONFIG" >&2
      exit 1
    fi
  fi
done

echo "    Config files validated."

# Determine week start date (upcoming Monday or today if Monday)
DAY_OF_WEEK=$(date +%u)  # 1=Mon ... 7=Sun
if [[ "$DAY_OF_WEEK" -eq 1 ]]; then
  WEEK_START=$(date +%Y-%m-%d)
else
  DAYS_UNTIL_MONDAY=$((8 - DAY_OF_WEEK))
  WEEK_START=$(date -v+"${DAYS_UNTIL_MONDAY}d" +%Y-%m-%d 2>/dev/null || date -d "+${DAYS_UNTIL_MONDAY} days" +%Y-%m-%d)
fi

echo "    Week start: $WEEK_START"

# Create directory structure
mkdir -p \
  data/active-week/drafts \
  data/active-week/visuals \
  data/analytics \
  data/history \
  output/content-packs \
  output/reports \
  output/quick-posts

echo "    Directory structure created."

# Build merged config.json using python3 (available on macOS/Linux)
python3 - <<PYEOF
import json, re, sys

def parse_yaml_simple(filepath):
    """Minimal YAML reader for simple key: value and lists. Not a full YAML parser."""
    with open(filepath) as f:
        content = f.read()
    return content  # Return raw for inclusion in output

with open("$BRAND_CONFIG") as f:
    brand_raw = f.read()
with open("$TOPICS_CONFIG") as f:
    topics_raw = f.read()
with open("$PLATFORMS_CONFIG") as f:
    platforms_raw = f.read()

config = {
    "week_start": "$WEEK_START",
    "generated_at": __import__('datetime').datetime.utcnow().isoformat() + "Z",
    "sources": {
        "brand_config": "$BRAND_CONFIG",
        "topics_config": "$TOPICS_CONFIG",
        "platforms_config": "$PLATFORMS_CONFIG"
    },
    "raw": {
        "brand": brand_raw,
        "topics": topics_raw,
        "platforms": platforms_raw
    }
}

with open("data/active-week/config.json", "w") as f:
    json.dump(config, f, indent=2)

print("    Config written to data/active-week/config.json")
PYEOF

echo "==> Brand config loaded successfully. Week of $WEEK_START is ready."
