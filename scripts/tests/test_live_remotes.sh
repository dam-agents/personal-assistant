#!/usr/bin/env bash
# The live verifier probes the same backup URL the backup uses (WORK_HOST, or the
# WORK_BACKUP_REMOTE override), never prints that URL, and tells a definition
# remote that reads but refuses a push from one that does both.
set -u
. "$(dirname "$0")/lib.sh"
sandbox
. "$SCRIPTS_DIR/lib/remote.sh"

# --- one URL, honoring the host and the full-URL override
assert_eq "https://github.com/acme/pa-work" \
  "$(unset WORK_HOST WORK_BACKUP_REMOTE; GITHUB_REPO_WORK=acme/pa-work work_remote_url)" "default host is github.com"
assert_eq "https://ghe.example.com/acme/pa-work" \
  "$(unset WORK_BACKUP_REMOTE; WORK_HOST=ghe.example.com GITHUB_REPO_WORK=acme/pa-work work_remote_url)" "WORK_HOST sets the backup host"
assert_eq "file:///x" \
  "$(WORK_HOST=ghe.example.com WORK_BACKUP_REMOTE=file:///x GITHUB_REPO_WORK=acme/pa-work work_remote_url)" "WORK_BACKUP_REMOTE wins"

# --- a definition checkout at $HOME with a local origin, and a local backup repo
write_config
g() { git -c user.name=t -c user.email=t@example.invalid -c init.defaultBranch=main "$@"; }
g init -q --bare "$SB/def.git"; g init -q --bare "$SB/work.git"
g -C "$SB" init -q; printf 'work/\n' > "$SB/.gitignore"
g -C "$SB" add .gitignore; g -C "$SB" commit -q -m init
g -C "$SB" remote add origin "$SB/def.git"; g -C "$SB" push -q origin HEAD:main

live() { HOME="$SB" WORK_DIR="$WORK" TZ=UTC GITHUB_REPO_WORK=acme/pa-work "$@" bash "$VERIFY" --live 2>/dev/null; }
line() { printf '%s\n' "$1" | grep -E "^(ok|warn|FAIL) +$2 " | cut -d' ' -f1; }

out="$(live env WORK_BACKUP_REMOTE="$SB/work.git")"
assert_eq ok "$(line "$out" live_state_remote)" "the backup check probes the override URL, like the backup"
assert_eq ok "$(line "$out" live_definition_push)" "a writable definition remote is reported writable"

secret="$SB/user-tok3n/missing.git"   # stands in for a credential-bearing URL, offline
out="$(live env WORK_BACKUP_REMOTE="$secret")"
assert_eq FAIL "$(line "$out" live_state_remote)" "an unreachable backup URL fails"
case "$out" in (*tok3n*) assert_eq absent present "the backup URL (and its credential) stays out of the output";;
  (*) assert_eq absent absent "the backup URL (and its credential) stays out of the output";; esac

# a remote that reads but refuses a push: a warn, never a green
g -C "$SB" remote set-url --push origin "$SB/missing.git"
out="$(live env WORK_BACKUP_REMOTE="$SB/work.git")"
assert_eq ok   "$(line "$out" live_definition_remote)" "the read-only remote still reads"
assert_eq warn "$(line "$out" live_definition_push)" "a read-only definition remote is a warn"

[ "$FAILURES" -eq 0 ]
