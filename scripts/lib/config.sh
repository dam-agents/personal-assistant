#!/usr/bin/env bash
# config.sh — the one reader for `work/CONFIG.md`. Sourced by every script that
# reads configuration: `preflight.sh` (the runtime) and `verify-onboarding.sh`
# (which judges the file the runtime will read).
#
# It lives here, once, because the two must agree byte for byte. A verifier that
# parses a value differently from the runtime passes a file the runtime then
# mis-parses — and two copies of a function drift silently, so there is one.
# Expects $CONFIG to be set by the caller.
#
# The contract these implement is stated in CLAUDE.md → **Runtime configuration**;
# change it here and there in the same PR, never in one alone.
#

# A scalar key: `- <key>: <value>`. The first match wins; a trailing `#` comment,
# surrounding whitespace and one layer of surrounding quotes/backticks are stripped.
cfg() { sed -n "s/^- $1:[[:space:]]*//p" "$CONFIG" 2>/dev/null | head -1 \
        | sed -e 's/[[:space:]]*#.*$//' -e 's/[[:space:]]*$//' \
              -e 's/^[`"'"'"']//' -e 's/[`"'"'"']$//'; }

# Rows of a `## <heading>` config table, bounded at the NEXT `## ` heading —
# an unbounded range would swallow every later table in the file.
cfg_table() { sed -n "/^## $1\$/,/^## /p" "$CONFIG" 2>/dev/null \
              | grep '^|' | tail -n +3; }

# The owner's addresses on their other channels (`owner_member_ids_extra`,
# docs/config.md): comma-separated `<channel>:<id>`, at most one per channel and
# never on the primary one. One line per entry: `ok <channel> <id>`, or
# `bad <n> <reason>` (<n> = the entry's position — never the ID itself).
# $1 = the primary channel; $2 = the raw value (default: read from CONFIG.md).
owner_extra() {
  local primary="${1:-slack}" raw n=0 seen=" " e ch id
  raw="${2-$(cfg owner_member_ids_extra)}"
  while IFS= read -r e; do
    e="$(printf '%s' "$e" | tr -d '[:space:]')"
    [ -n "$e" ] || continue
    n=$((n+1)); ch="${e%%:*}"; id="${e#*:}"
    case "$e" in (slack:*|telegram:*) ;;
      (*) echo "bad $n not <slack|telegram>:<id>"; continue;; esac
    if [ "$ch" = "$primary" ]; then echo "bad $n $ch is owner_channel — owner_member_id is its one address"; continue; fi
    case "$seen" in (*" $ch "*) echo "bad $n a second $ch address — one per channel"; continue;; esac
    seen="$seen$ch "
    case "$ch" in
      (slack) [[ $id =~ ^[UW][A-Z0-9]{2,}$ ]] || { echo "bad $n not a Slack member ID (U…/W…)"; continue; };;
      (telegram) [[ $id =~ ^[1-9][0-9]{2,}$ ]] || { echo "bad $n not a Telegram user ID (a positive number, never a group)"; continue; };;
    esac
    echo "ok $ch $id"
  done <<EOT
$(printf '%s' "$raw" | tr ',' '\n')
EOT
}
