#!/usr/bin/env bash
# The owner is a (channel, ID) pair: owner_member_id on owner_channel, plus at most one
# owner_member_ids_extra address per other channel. Unset → behavior as before; one bad
# entry → no extra address is honored, and the verifier names the entry, never the ID.
set -u
. "$(dirname "$0")/lib.sh"
sandbox
write_config
sender() { run_preflight sender "$1" "$2" | jq -r '[.owner, (.address // "none")] | join(" ")'; }
set_extra() {
  grep -v '^- owner_member_ids_extra:' "$WORK/CONFIG.md" > "$SB/cfg" && mv "$SB/cfg" "$WORK/CONFIG.md"
  printf -- '- owner_member_ids_extra: %s\n' "$1" >> "$WORK/CONFIG.md"
}
verify_extra() { HOME="$SB" WORK_DIR="$WORK" bash "$VERIFY" --config 2>/dev/null | grep 'cfg_owner_member_ids_extra'; }

# --- unset: exactly the primary address, as before
assert_eq "true primary" "$(sender slack U0123ABCD)" "primary address is the owner"
assert_eq "false none"   "$(sender slack U0999ZZZZ)" "another Slack member is not"
assert_eq "false none"   "$(sender telegram 123456789)" "no Telegram address without the key"
assert_eq "false none"   "$(sender telegram U0123ABCD)" "the primary ID on another channel is not the owner"
assert_eq 0 "$(run_preflight brief | jq '.config.owner_member_ids_extra | length')" "config carries no extra address"

# --- one address on the other channel
set_extra 'telegram:123456789   # my phone'
assert_eq "true extra" "$(sender telegram 123456789)" "the listed Telegram address is the owner"
assert_eq "false none" "$(sender telegram 987654321)" "another Telegram user is not"
assert_eq "false none" "$(sender slack 123456789)"    "the extra ID on the wrong channel is not"
assert_eq "true primary" "$(sender slack U0123ABCD)"  "the primary address still is"
assert_eq '[{"channel":"telegram","id":"123456789"}]' \
  "$(run_preflight brief | jq -c '.config.owner_member_ids_extra')" "config carries the parsed entry"
assert_contains "ok   cfg_owner_member_ids_extra — extra owner address on: telegram" "$(verify_extra)" "verifier accepts one per channel"

# --- what breaks the rule fails closed: none honored, verifier FAILs without the ID
for bad in 'telegram:123456789, telegram:555555555' 'slack:U0999ZZZZ' 'telegram:-100123456' 'whatsapp:123456789' '123456789'; do
  set_extra "$bad"
  assert_eq "false none" "$(sender telegram 123456789)" "'$bad' honors no extra address"
  assert_contains "FAIL cfg_owner_member_ids_extra" "$(verify_extra)" "verifier fails '$bad'"
  assert_eq 0 "$(verify_extra | grep -c '123456789\|555555555\|U0999ZZZZ')" "verifier names no ID for '$bad'"
  assert_contains "owner_member_ids_extra is invalid" "$(run_preflight brief | jq -r '.logs[]')" "the run reports '$bad'"
done
assert_eq "true primary" "$(sender slack U0123ABCD)" "a bad extra never costs the primary address"

# --- empty value: none, and nothing to report
set_extra ''
assert_eq "" "$(verify_extra)" "empty value is silent"
assert_eq "false none" "$(sender telegram 123456789)" "empty value honors nothing"

exit $FAILURES
