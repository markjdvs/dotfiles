---
name: overview-mr
description: Walk a reviewer through every file of a merge request, grouped by concern, with the reason, why it belongs in this MR, the blast radius and the risk of each, backed by evidence from the repo and its pipeline.
disable-model-invocation: true
---

# Overview of a merge request

An overview is the reviewer's map of an MR: every changed file accounted for once, placed in the concern it serves, with four things said about it and each thing backed by evidence the reviewer can click. It is written for someone who knows the domain but has not followed the branch.

## Steps

1. Run `scripts/mr-manifest.sh [<iid>|<url>]` from the repo's worktree. It writes a manifest directory next to the worktree, outside the repo: the MR metadata, description, commits, per-file stat, one diff per file and the head pipeline's jobs. Done when the script prints the manifest path and the file count.

2. Read `description.md` and `commits.txt` for the stated intent, then `jobs.txt` for what the pipeline has already proven at this head. Done when you can say in one sentence what the MR claims to do and which jobs passed, failed or wait on a hand.

3. Group every path in `files.txt` by concern. Default groups, dropped when empty and renamed to the repo's own words when it has them: pipeline; infrastructure configuration; infrastructure resources; runtime code; tests; data and migration record; documentation. A file sits in exactly one group. Done when the groups together list every line of `files.txt` once.

4. For each file, read its diff from `diffs/` and write the four fields. Lean on what the diff shows, not on the description's account of it; where they disagree, say so.
   - **Reason**: what the change does and the problem it answers, in the repo's own terms.
   - **Need now**: why it earns its place in this MR rather than a later one. If the honest answer is that it could wait, say that.
   - **Impact**: the blast radius once merged, for every environment the pipeline reaches, including the ones the change leaves alone. "Unchanged in X" is a claim and gets evidence like any other.
   - **Risk**: the failure mode if the change is wrong, where it shows up (which job, log, metric or user), and how it is undone.
   Done when every file in every group has all four fields.

5. Cite evidence where a field makes a factual claim: a job from `jobs.txt` with its status, a commit, a judge or lint log, a value read from the account. A field with no evidence available says so rather than borrowing certainty. Done when no field asserts a proof it does not point at.

6. Check the whole against `files.txt`: every path present exactly once, no group empty, no field missing. Done when that holds; then deliver.

## Shape of the result

Headers per group. Under each, one paragraph per file opening with the path in bold, then the four fields as labelled sentences in the order Reason, Need now, Impact, Risk. Files that share a reason and a risk may share one paragraph when the diff is the same change applied to several paths, and the paragraph names every path. No closing summary; the groups are the summary.
