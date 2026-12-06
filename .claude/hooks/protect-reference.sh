#!/usr/bin/env bash
# protect-reference.sh
#
# Claude Code PreToolUse hook. Blocks Edit, Write, MultiEdit, and NotebookEdit
# on anything under validation/reference/, whose files are immutable
# (CLAUDE.md, hard rule 1).
#
# Reads the hook's JSON payload on stdin. Exit 2 blocks the tool call and
# sends stderr back to Claude; exit 0 lets it proceed. Uses only bash, sed,
# grep, and tr, so it runs in Git Bash on Windows and natively on macOS.

payload=$(cat)

# Pull the target path out of the payload: file_path for Edit/Write/MultiEdit,
# notebook_path for NotebookEdit. The value is a JSON string, so it may
# contain escaped characters (Windows paths arrive as C:\\Users\\...).
raw=$(printf '%s' "$payload" \
  | grep -oE '"(file_path|notebook_path)"[[:space:]]*:[[:space:]]*"([^"\\]|\\.)*"' \
  | head -n 1 \
  | sed -E 's/^"[a-z_]+"[[:space:]]*:[[:space:]]*"//; s/"$//')

[ -z "$raw" ] && exit 0

# Normalize: unescape \\ and \", turn backslashes into forward slashes,
# lower-case (Windows paths are case-insensitive), and collapse "/./" and
# "dir/../" so a path cannot step around the check.
path=$(printf '%s' "$raw" \
  | sed -E 's/\\\\/\\/g; s/\\"/"/g' \
  | tr '\\' '/' \
  | tr '[:upper:]' '[:lower:]')
path=$(printf '%s' "$path" | sed -E 's#/+#/#g; s#/\./#/#g')
while printf '%s' "$path" | grep -qE '/[^/]+/\.\./'; do
  path=$(printf '%s' "$path" | sed -E 's#/[^/]+/\.\./#/#')
done

if printf '%s' "$path" | grep -qE '(^|/)validation/reference(/|$)'; then
  echo "Blocked by .claude/hooks/protect-reference.sh: files under validation/reference/ are immutable (CLAUDE.md, hard rule 1). If a test disagrees with a reference value, stop and report the discrepancy to the owner." >&2
  exit 2
fi

exit 0
