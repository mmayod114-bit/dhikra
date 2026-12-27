#!/usr/bin/env bash
# حفظ تلقائي كل 5 دقائق في فرع autosave/<اسم الجهاز> دون لمس فرعك أو ملفاتك.
cd "$(git rev-parse --show-toplevel)" || exit 1
ref="refs/heads/autosave/${CODESPACE_NAME:-local}"
last=""
while sleep 300; do
  idx=$(mktemp); cp "$(git rev-parse --git-dir)/index" "$idx"
  GIT_INDEX_FILE=$idx git add -A
  # ملفات أكبر من 95MB يرفضها GitHub
  find . -path ./.git -prune -o -type f -size +95M -print | while read -r f; do GIT_INDEX_FILE=$idx git rm -q --cached --ignore-unmatch "$f"; done
  tree=$(GIT_INDEX_FILE=$idx git write-tree); rm -f "$idx"
  [ "$tree" = "$last" ] && continue
  c=$(git commit-tree "$tree" -p HEAD -m "autosave $(date -u +%FT%TZ)") && git push -qf origin "$c:$ref" && last=$tree
done
