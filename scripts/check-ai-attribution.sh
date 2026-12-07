#!/bin/sh
#
# Reject AI attribution text in commit messages, staged changes, PR text,
# PR diffs and comments.
#
# Usage:
#   check-ai-attribution.sh message <commit-msg-file>
#   check-ai-attribution.sh staged
#   check-ai-attribution.sh range <git-range>
#   check-ai-attribution.sh text    (reads stdin)
#   check-ai-attribution.sh diff    (reads a unified diff from stdin; added lines only)

set -u

# The names are assembled at runtime so this file never contains the blocked
# phrases itself (it is scanned like every other file).
CLAUDE="Cla""ude"
AI_NAME="${CLAUDE} Co""de"
PATTERNS="Co-Authored-By: ${AI_NAME}|Co-Authored-By: ${CLAUDE}|(Generated|Made|Built) (with|by) \[?${AI_NAME}\]?|(Generated|Made|Built) (with|by) \[?${CLAUDE}\]?|cla""ude.com/cla""ude-code|noreply@anthrop""ic.com"

report_and_exit() {
    where=$1
    matches=$2

    if [ -n "$matches" ]; then
        printf '\nERROR: AI attribution text found in %s.\n' "$where" >&2
        printf '%s\n' "$matches" | sed 's/^/  /' >&2
        printf '\nRemove the attribution text and try again.\n\n' >&2
        exit 1
    fi
}

check_text() {
    where=$1
    data=$2
    matches=$(printf '%s\n' "$data" | grep -Ein "$PATTERNS" || true)
    report_and_exit "$where" "$matches"
}

check_added_lines() {
    where=$1
    data=$2
    matches=$(printf '%s\n' "$data" | grep -Ein "^\+.*(${PATTERNS})" || true)
    report_and_exit "$where" "$matches"
}

mode=${1:-}

case "$mode" in
    message)
        [ $# -ge 2 ] || { echo "Missing commit message file." >&2; exit 2; }
        check_text "the commit message" "$(cat "$2")"
        ;;
    staged)
        check_added_lines "the staged changes" "$(git diff --cached -U0 --no-color)"
        ;;
    range)
        [ $# -ge 2 ] || { echo "Missing git range." >&2; exit 2; }
        check_text "commit messages in $2" "$(git log --format='%B' "$2")"
        check_added_lines "changes in $2" "$(git diff -U0 --no-color "$2")"
        ;;
    text)
        check_text "the supplied text" "$(cat)"
        ;;
    diff)
        check_added_lines "the supplied diff" "$(cat)"
        ;;
    *)
        echo "Usage: $0 message <file> | staged | range <git-range> | text | diff" >&2
        exit 2
        ;;
esac
