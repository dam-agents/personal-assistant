#!/usr/bin/env bash
# Pairing binds an owner address from platform metadata (docs/privacy.md -> Pairing an
# owner address): the code lives only as a hash, a match records a candidate and never
# CONFIG.md, a wrong channel or too many wrong codes win nothing, and the audit flags a
# pairing left open.
set -u
. "$(dirname "$0")/lib.sh"
sandbox
write_config
cp "$WORK/CONFIG.md" "$SB/config.before"
pair() { run_preflight pair "$@"; }
field() { printf '%s' "$1" | jq -r "if .$2 == null then \"none\" else .$2 end"; }

# --- start: a code in the output, only its hash on disk
out="$(pair start telegram)"
code="$(field "$out" code)"
assert_eq pending "$(field "$out" state)" "start opens a pending pairing"
assert_contains "PA-" "$code" "start returns a code"
assert_eq 0 "$(grep -c "$code" "$WORK/PAIRING")" "the code itself never lands in work/"
assert_eq true "$(run_preflight sender telegram 555 | jq -r '.pairing')" "an unknown sender on the paired channel sees a pending pairing"
assert_eq false "$(run_preflight sender slack U0999ZZZZ | jq -r '.pairing')" "another channel does not"
assert_eq false "$(run_preflight sender slack U0123ABCD | jq -r '.pairing')" "the owner never gets the pairing flag"

# --- claim: wrong channel and wrong code win nothing
assert_eq false "$(field "$(pair claim slack U0999ZZZZ "$code")" matched)" "the right code on the wrong channel does not match"
assert_eq false "$(field "$(pair claim telegram 555 PA-WRONG1)" matched)" "a wrong code does not match"
lower="$(printf '%s' "$code" | tr '[:upper:]' '[:lower:]')"
out="$(pair claim telegram 555 " $lower ")"
assert_eq true "$(field "$out" matched)" "the code matches case- and space-insensitively"
assert_eq claimed "$(field "$out" state)" "a match leaves a claimed pairing"
assert_eq telegram:555 "$(field "$out" candidate)" "the candidate is the sender's channel and ID"
assert_eq false "$(field "$(pair claim telegram 666 "$code")" matched)" "a code is consumed by its first match"
assert_eq "" "$(diff "$SB/config.before" "$WORK/CONFIG.md")" "pairing never writes CONFIG.md"

# --- audit: an open pairing is a warn; clear closes it
assert_eq warn "$(run_preflight audit | jq -r '.checks[] | select(.id=="pairing") | .status')" "an open pairing warns"
assert_eq 0 "$(run_preflight audit | jq -r '.checks[] | select(.id=="pairing") | .detail' | grep -c 555)" "the audit names no candidate ID"
assert_eq none "$(field "$(pair clear)" state)" "clear removes the pairing"
assert_eq ok "$(run_preflight audit | jq -r '.checks[] | select(.id=="pairing") | .status')" "no pairing is green"

# --- attempts: five wrong codes void it, and the right one then fails too
code="$(field "$(pair start telegram)" code)"
for i in 1 2 3 4 5; do pair claim telegram 555 PA-WRONG1 >/dev/null; done
out="$(pair claim telegram 555 "$code")"
assert_eq false "$(field "$out" matched)" "after five wrong codes the right one is refused"
assert_eq void "$(field "$out" state)" "the pairing is void"

# --- expiry
pair start telegram >/dev/null
sed -i.bak 's/ expires=[0-9]*/ expires=1/' "$WORK/PAIRING" && rm -f "$WORK/PAIRING.bak"
assert_eq expired "$(field "$(pair status)" state)" "a pairing past its expiry is expired"
assert_eq false "$(run_preflight sender telegram 555 | jq -r '.pairing')" "an expired pairing is not offered"

# --- bad input fails closed
assert_contains "channel must be" "$(field "$(pair start whatsapp)" error)" "start refuses an unknown channel"
mkdir -p "$SB/bin"; for t in sha256sum shasum; do printf '#!/bin/sh\nexit 127\n' > "$SB/bin/$t"; chmod +x "$SB/bin/$t"; done
out="$(PATH="$SB/bin:$PATH" run_preflight pair start telegram)"
assert_contains "no sha256 tool" "$(field "$out" error)" "start without a hash tool fails instead of storing an empty hash"
assert_eq none "$(field "$out" code)" "and hands out no code"
pair clear >/dev/null

exit $FAILURES
