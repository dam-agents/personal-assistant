# Changelog

**Migration instructions, not a change log.** Per version, the idempotent **Upgrade**
steps a deployed instance applies when crossing it — what to run, update, or change
(schedules, config keys, state formats). Most versions need nothing. What changed and
why lives in the PR and commit history, not here. Consumed by the version check
([docs/persistence.md](docs/persistence.md) → **Definition version & upgrade**);
authoring rules: [docs/self-modification.md](docs/self-modification.md) §12.

## 1.8.0 — 2026-12-03

**Upgrade:**

Nothing to install: every run now reads `work/MEMORY.md`, and the weekly review adds new
`## Observed` entries ([docs/preferences.md](docs/preferences.md)). Existing
`- [observed YYYY-MM-DD]` entries stay valid and read as `×1`; the audit's `memory_bounds`
now also warns on an entry last seen over 90 days ago.

## 1.7.0 — 2026-12-03

**Upgrade:**

Nothing to install. An owner address can now be paired instead of pasted
([docs/privacy.md](docs/privacy.md) → **Pairing an owner address**) — in the direct session
only, whenever the owner wants to re-bind or add one. The audit's new `pairing` check is
green while no `work/PAIRING` exists.

## 1.6.0 — 2026-12-03

**Upgrade:**

Nothing to install. The weekly audit gains `injection_scan` ([docs/audit.md](docs/audit.md)):
a `fail` on the first run is real — show the owner what sits in `work/MEMORY.md` and remove
it only with their confirmation. The memory write rules in
[docs/preferences.md](docs/preferences.md) are re-read per run.

## 1.5.0 — 2026-12-03

**Upgrade:**

1. A new optional `work/CONFIG.md` key, `owner_member_ids_extra` — missing → no extra
   address, behavior unchanged. Offer it to the owner once, in the direct session: their own
   address on another channel the platform granted, one per channel, lets them write from
   there too and get the reply there; briefs and reviews still go to `owner_member_id`.
   Write it only if they confirm, then run `bash "$HOME/scripts/verify-onboarding.sh"` and
   apply every `FAIL` line's `fix:`.
2. Every inbound message is now identified with `preflight.sh sender <channel> <id>`
   ([docs/conversation.md](docs/conversation.md)) — nothing to install.

## 1.4.2 — 2026-12-03

**Upgrade:**

Nothing — the scripts are read per run. `verify-onboarding.sh --live` no longer leaves
`sent=0` lines in `work/BRIEF.log` / `work/REVIEW.log`; lines it left before age out of the
audit's 7-day window on their own.

## 1.4.1 — 2026-12-03

**Upgrade:**

1. A `GITHUB_REPO_WORK` backup repo off github.com is reached through the new `WORK_HOST`
   env var (README → **Environment variables**). An instance that set the undocumented
   `WORK_BACKUP_REMOTE` keeps working unchanged; **owner-only:** replacing it with
   `WORK_HOST` is optional.
2. Run `bash "$HOME/scripts/verify-onboarding.sh" --live` and apply every `FAIL` line's
   `fix:`. A new `warn live_definition_push` means the definition remote is read-only
   here: definition changes stay local branches until a push credential for its host is
   granted ([docs/persistence.md](docs/persistence.md) → **Local-only mode (no GitHub)**).

## 1.4.0 — 2026-10-12

**Upgrade:**

1. The owner's artifact library is a new exit ([docs/privacy.md](docs/privacy.md) →
   **Artifacts**) — nothing to install: `work/artifacts/` and `work/ARTIFACTS.log` are
   created by the first publish, and the audit's new `artifact_visibility` check stays green
   until a page goes past Private.
2. A new `work/CONFIG.md` key, `artifact_sharing` — missing → `never`: Private pages only,
   and no artifact goes past Private even when the owner asks. Offer it to the owner once:
   `confirm` lets the agent share or publish an artifact on their explicit request or
   confirmation. Write it only if they confirm, then run
   `bash "$HOME/scripts/verify-onboarding.sh"` and apply every `FAIL` line's `fix:`.

## 1.3.0 — 2026-09-21

**Upgrade:**

1. The privacy and security rules have one home, [docs/privacy.md](docs/privacy.md), and
   are read on demand — nothing to install. Two of them tighten existing behavior with no
   action needed: a sender who is not `owner_member_id` is now told nothing rather than
   answered helpfully, and `owner_member_id` (plus lifting a lockdown) can no longer be
   changed from the channel at any `dm_control`.
2. Two new `work/CONFIG.md` keys, both with a default that needs no edit —
   `stranger_policy` (missing → `decline`) and `memory_inference` (missing → `enabled`,
   which is the behavior so far). Offer them to the owner once, in one message:
   `stranger_policy: ignore` makes the agent not reply at all to anyone else, and
   `memory_inference: disabled` stops it writing down patterns it merely noticed, leaving
   `## Observed` empty. Write only what they confirm, then run
   `bash "$HOME/scripts/verify-onboarding.sh"` and apply every `FAIL` line's `fix:`.
3. The weekly audit gains two checks that need no setup: `secret_scan` (a credential-shaped
   string anywhere under `work/`) and `log_hygiene` (a live task title found verbatim in a
   log file). Both report the file or the ID, never the value. A `fail` on the first run is
   real — clean the field and have the owner rotate the credential
   ([docs/audit.md](docs/audit.md)).

## 1.2.0 — 2026-09-21

**Upgrade:**

1. GitHub is optional from here on. An instance that has it keeps working unchanged; one
   without it is now a supported deployment ([docs/persistence.md](docs/persistence.md) →
   **Local-only mode (no GitHub)**). If `work/CONFIG.md` has no `- definition_repo:` bullet,
   add it — an empty value is allowed and selects local-only — then run
   `bash "$HOME/scripts/verify-onboarding.sh"` and apply every `FAIL` line's `fix:`.
2. The starter kit now creates all three schedules enabled; `work/CONFIG.md` remains the
   only gate on what is actually sent. Check with `mcp__platform-outbound__list_schedules`
   that each `personal-assistant-*` schedule is enabled exactly when its key is
   (`daily_brief`, `weekly_review`; the audit schedule always), and bring any that disagrees
   into line ([ONBOARDING.md](ONBOARDING.md) Step 4).

## 1.1.0 — 2026-09-21

**Upgrade:**
Nothing for an instance that is already onboarded — `kit.yaml` only describes how a *new*
agent is created. An instance whose schedules came from the kit: check with
`mcp__platform-outbound__list_schedules` that each `personal-assistant-*` schedule carries
the verbatim task text of [ONBOARDING.md](ONBOARDING.md) Step 4 and is enabled exactly when
its `work/CONFIG.md` key is, and bring any that is not into line.

## 1.0.0 — 2026-09-18

**Upgrade:**
Nothing — initial version; onboarding records it (`work/VERSION`).
