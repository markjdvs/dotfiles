#!/usr/bin/env bash
# Gathers everything an overview of a merge request rests on, into one directory the agent then reads file by file:
# the MR's title, description, source and target, the commits and the per-file stat against the target, one diff file per
# changed path, and the head pipeline's jobs with their statuses so a claim such as "deployed green with no changes" can be
# cited rather than asserted. Read-only; nothing is pushed or changed.
# Dependencies: git, glab (authenticated to the MR's GitLab), jq, python3.
# Usage: mr-manifest.sh [<mr iid> | <mr url>] [--out <dir>]
#   Run inside the repo's worktree. With no iid the MR of the current branch is used. The default --out is
#   ../overview-mr/<iid>, the task dir's artefact subdirectory next to the worktree, never inside the repo.
set -euo pipefail
die() { echo "mr-manifest: $*" >&2; exit 1; }
for t in git glab jq python3; do command -v "$t" >/dev/null || die "$t is not installed"; done
git rev-parse --show-toplevel >/dev/null 2>&1 || die "run this from inside the repository worktree"
ref=""; out=""
while [ $# -gt 0 ]; do case "$1" in --out) out="$2"; shift 2;; *) ref="$1"; shift;; esac; done
root=$(git rev-parse --show-toplevel)
if [ -z "$ref" ]; then
  branch=$(git branch --show-current); [ -n "$branch" ] || die "detached HEAD and no MR given; pass the MR iid or URL"
  ref=$(glab mr list --source-branch "$branch" --output json 2>/dev/null | jq -r '.[0].iid // empty'); [ -n "$ref" ] || die "no open MR for branch $branch; pass the MR iid or URL"
fi
ref="${ref##*/}"
mr=$(glab mr view "$ref" --output json) || die "glab cannot read MR $ref"
iid=$(jq -r .iid <<<"$mr"); pid=$(jq -r .project_id <<<"$mr")
src=$(jq -r .source_branch <<<"$mr"); tgt=$(jq -r .target_branch <<<"$mr"); head=$(jq -r .sha <<<"$mr")
[ -n "$out" ] || out="$(dirname "$root")/overview-mr/$iid"
mkdir -p "$out/diffs"; out=$(cd "$out" && pwd)
git fetch origin --quiet "$tgt" "$src" 2>/dev/null || die "cannot fetch origin/$tgt and origin/$src"
git cat-file -e "$head^{commit}" 2>/dev/null || die "MR head $head is not in this clone; fetch the branch first"
jq '{iid,title,state,source_branch,target_branch,sha,web_url,author:.author.username,approved_by:[.approved_by[]?.user.username],head_pipeline:{id:.head_pipeline.id,status:.head_pipeline.status,web_url:.head_pipeline.web_url}}' <<<"$mr" > "$out/mr.json"
jq -r .description <<<"$mr" > "$out/description.md"
base=$(git merge-base "origin/$tgt" "$head")
git log --format='%h %s%n%b%n---' "$base..$head" > "$out/commits.txt"
git diff --stat=200 "$base" "$head" > "$out/stat.txt"
git diff --name-status "$base" "$head" > "$out/files.txt"
while IFS=$'\t' read -r status path rest; do
  p="${rest:-$path}"; safe=$(printf '%s' "$p" | tr '/' '__')
  git diff "$base" "$head" -- "$p" > "$out/diffs/$safe.diff"
done < "$out/files.txt"
pipe=$(jq -r '.head_pipeline.id // empty' <<<"$mr")
if [ -n "$pipe" ]; then
  glab api "projects/$pid/pipelines/$pipe/jobs?per_page=100" > "$out/jobs.raw.json" 2>/dev/null || true
  python3 -I - "$out/jobs.raw.json" "$out/jobs.txt" <<'PY'
import json, sys
raw = open(sys.argv[1], 'rb').read().decode('utf-8', 'replace')
try: jobs = json.loads(raw, strict=False)
except Exception: jobs = []
with open(sys.argv[2], 'w') as f:
    for j in sorted(jobs, key=lambda j: (j.get('stage', ''), j.get('name', ''))):
        f.write(f"{j.get('id')}\t{j.get('stage')}\t{j.get('name')}\t{j.get('status')}\t{j.get('web_url','')}\n")
PY
  rm -f "$out/jobs.raw.json"
else
  : > "$out/jobs.txt"
fi
n=$(wc -l < "$out/files.txt" | tr -d ' ')
echo "manifest for !$iid ($src -> $tgt, head ${head:0:8}) in $out"
echo "files: $n  commits: $(grep -c '^---$' "$out/commits.txt")  pipeline: $(jq -r '.head_pipeline.status // "none"' "$out/mr.json")  jobs: $(wc -l < "$out/jobs.txt" | tr -d ' ')"
echo "read: $out/description.md $out/commits.txt $out/stat.txt $out/jobs.txt then one $out/diffs/<path>.diff per line of $out/files.txt"
