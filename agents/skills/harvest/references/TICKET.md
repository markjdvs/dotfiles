# Ticket draft

One file per ticket at `<task-dir>/harvest/tickets/<slug>.md`. The first line is the summary; the second is the type; `scripts/jira-create` reads both and publishes the rest as the description.

```markdown
# <summary: the observable problem or the change, under 80 chars>
Type: <Bug | Task | Improvement>

## Context

Where this came up and what was being done: environment, tenant, date, the pipeline or session. Written for a teammate who was not there.

## Problem

What is wrong or missing, as observed, with the cost it carries. Evidence a reader can chase: pipeline, job, log group and window, Rollbar item, MR.

## Proposed solution

The behaviour or structure that should exist afterwards. Behaviour, not files.

## Acceptance criteria

- [ ] An observable condition that proves the problem is gone.
- [ ] A second one if the first does not cover the cost.
```

Infer the type from the evidence: an existing behaviour that is wrong is a **Bug**; new tooling, a script or a one-off change is a **Task**; a change to how something already works for the better is an **Improvement**.

Rules:

- No session-relative time or "we noticed"; a reader has only the ticket.
- No code snippets or file paths; they go stale. A reader opens the repo for those.
- One ticket per problem. Two friction entries with one cause are one ticket.
