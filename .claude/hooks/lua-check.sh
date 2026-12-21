#!/usr/bin/env bash
# PostToolUse hook: format + lint an edited Lua file. Silent no-op if tools are missing.
file=$(jq -r '.tool_input.file_path // empty')
[[ "$file" == *.lua && -f "$file" ]] || exit 0
[[ "$file" == */deps/* ]] && exit 0

command -v stylua >/dev/null && stylua "$file"
if command -v selene >/dev/null; then
  cd "$CLAUDE_PROJECT_DIR" || exit 0
  if ! out=$(selene --display-style quiet "$file" 2>&1); then
    echo "selene found issues in $file:" >&2
    echo "$out" >&2
    exit 2   # feed lint errors back to Claude
  fi
fi
exit 0
