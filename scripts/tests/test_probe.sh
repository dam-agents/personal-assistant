#!/usr/bin/env bash
# verify-onboarding.sh --live probes every run type through the pre-flight. A probe
# is not a run: it must leave no run line (the audit counts those as runs), wake no
# snooze (the real brief reports it), and sweep nothing — while a real run still does.
set -u
. "$(dirname "$0")/lib.sh"
sandbox

write_config
task_header "$WORK/TASKS.md"
task_header "$WORK/TASKS-archive.md"
echo 0 > "$WORK/TASKS-counter"

# nothing due: a real brief and review would each end with a sent=0 line
vout="$(HOME="$SB" WORK_DIR="$WORK" TZ=UTC bash "$VERIFY" --live 2>/dev/null)"
for m in brief review audit; do
  assert_contains "ok   live_preflight_$m" "$vout" "the live pass probes $m"
done
assert_eq 0 "$(cat "$WORK/BRIEF.log" "$WORK/REVIEW.log" 2>/dev/null | grep -c .)" "a probe writes no run line"

# a snooze ending today and housekeeping the audit would sweep
add_row "$WORK/TASKS.md" T-0001 snoozed - "$(day 0)" "$(day -9)T08:00:00Z" "$(day -9)T08:00:00Z" dm "Snooze ends today"
echo 1 > "$WORK/TASKS-counter"
printf '%sT08:00:00Z msg=m1 intent=answer action=answered\n' "$(day -120)" > "$WORK/INBOX.log"
printf '{"ts":"%sT08:00:00Z","level":"info"}\n' "$(day -30)" > "$WORK/logs/events-$(day -30).jsonl"

HOME="$SB" WORK_DIR="$WORK" TZ=UTC bash "$VERIFY" --live >/dev/null 2>&1
assert_eq 1 "$(grep -c '^| T-0001 | snoozed |' "$WORK/TASKS.md")" "a probe wakes no snooze"
assert_eq 1 "$(grep -c . "$WORK/INBOX.log")" "a probe trims no ledger line"
assert_eq 1 "$(ls "$WORK"/logs/events-"$(day -30)".jsonl 2>/dev/null | grep -c .)" "a probe removes no events file"

# the same state through a real run: the snooze wakes, and an idle review logs itself
out="$(run_preflight brief)"
assert_eq 1 "$(printf '%s' "$out" | jq '.waking | length')" "the real brief still reports the wake"
mv "$WORK/TASKS.md" "$WORK/TASKS.keep"; task_header "$WORK/TASKS.md"
run_preflight review >/dev/null
assert_eq 1 "$(grep -c 'sent=0 reason=nothing_due' "$WORK/REVIEW.log" 2>/dev/null)" "a real idle review writes its run line"

exit $FAILURES
