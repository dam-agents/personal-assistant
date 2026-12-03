#!/usr/bin/env bash
# remote.sh — the one home of the work/ backup remote's URL. Sourced by
# `work-backup.sh` (which pushes to it) and `verify-onboarding.sh --live` (which
# probes it): a verifier that probes a different URL than the backup uses
# reports a false failure — or a false pass.
#
#   WORK_BACKUP_REMOTE   full URL, wins when set
#   WORK_HOST            host of $GITHUB_REPO_WORK (default github.com) —
#                        set it for a GitHub Enterprise backup repo
#   GITHUB_REPO_WORK     <owner>/<repo>
work_remote_url() {
  printf '%s\n' "${WORK_BACKUP_REMOTE:-https://${WORK_HOST:-github.com}/${GITHUB_REPO_WORK:-}}"
}
