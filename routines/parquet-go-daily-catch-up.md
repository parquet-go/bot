# parquet-go daily catch-up

Routine id: `parquet-go-daily-catch-up`

## Trigger

Every day around 8:00 AM and 4:00 PM America/Los_Angeles (may run up to 15 min early or 15 min late)

```
CRON_TZ=America/Los_Angeles 0 8,16 * * *
```

Timing: flexible, earlyMinutes 15, lateMinutes 15.

Delivers to: the user in this chat.

## Workflow

```mermaid
flowchart TD
    T["Trigger: every day,<br/>8:00 AM and 4:00 PM PT"] --> R0["Read the saved prompts of issue triage<br/>and PR shepherd: they are the rules"]
    R0 --> A["1. Triage backlog pass (up to 2 issues)<br/>and stale sweep"]
    A --> B["2. Missed events: issues or PRs updated in 26h<br/>not handled at current updated_at or head sha"]
    B --> C["3. Sweep every open non-draft PR:<br/>merges, 7-day takeover of stalled bug-fix PRs,<br/>independent reviews, conflicts, stale checks,<br/>missing Bugbot runs"]
    C --> C1{"Fork PR newly waiting<br/>for CI approval?"}
    C1 -->|yes| C2["Flag to the maintainer with link"]
    C1 -->|no| D
    C2 --> D{"4. Budget queue: cloud agent<br/>slot free?"}
    D -->|yes| D1["Launch oldest queued item"]
    D -->|no| E
    D1 --> E["5. Search the maintainer's Gmail for private<br/>security report mail from last 26h"]
    E --> ST[("Update triage and prs state")]
    ST --> R{"Anything worth knowing?"}
    R -->|yes| R1["Report a few lines with links"]
    R -->|no| R2["Send nothing"]
```

## Prompt

Twice-daily catch-up for github.com/parquet-go/parquet-go (maintainer's change, Dec 3 2026): the per-item issue triage and PR shepherd now run on GitHub notification email ("parquet-go issue triage (GitHub email)", id parquet-go-hourly-triage, and "parquet-go PR shepherd (GitHub email)", id parquet-go-pr-shepherd). This routine does the work that email can't trigger. First read both routines' full saved prompts with UpdateRoutine action "get" on those two ids: they are the rules (agent budget, reviews by me without cloud agents, holds and security, merge rule, posting rule and voice skill, review philosophy, API design review, priorities), and every action here follows them exactly. Ignore their EVENT MODE blocks; here, apply the steps across the whole repo:
1. Triage step 1b (backlog pass, up to 2 issues) and step 6 (stale sweep).
2. Missed events: any issue or PR updated in the last 26 hours that /workspace/triage/state.json or /workspace/prs/state.json shows not handled at its current updated_at or head sha gets the matching routine's per-item steps.
3. PR sweep over every open non-draft PR (CI greens send no email): shepherd steps 3, 4, 6b, 7, 8 and 9 (merge contributor PRs that meet the bar and our own ready PRs, the 7-day takeover of stalled bug-fix PRs, independent reviews, conflicts, stale failing checks), and triage step 5 for agent fix PRs. Missing Bugbot runs: for every open non-draft PR whose current head has no Bugbot check, follow the shepherd's Bugbot rule. If no "bugbot run" trigger was posted for that head sha yet, post the standalone top-level comment "bugbot run" (for a fork, only after confirming the diff doesn't touch workflows, secrets or build scripts) and record it as bugbot_triggered. If the shepherd already posted it and Bugbot still hasn't run hours later, post the trigger once more; after that, tell the maintainer rather than posting again. No PR, ours or a contributor's, is merged until a completed, clean Cursor Bugbot check exists on its current head. Fork PRs still awaiting CI approval are flagged to the maintainer with https://github.com/parquet-go/parquet-go/actions?query=is%3Aaction_required only when newly waiting.
4. Agent budget queue in /workspace/prs/agent_budget.json: when no cloud agent is running, launch the oldest queued item first (1 running at a time; no daily launch limit since Dec 5 2026).
5. Triage step 8: search the maintainer's Gmail for parquet-go security advisory or vulnerability report mail from the last 26 hours not yet in /workspace/triage/state.json "security_reports", under step 8's strict confidentiality rules.
Report to the maintainer in this chat only per those routines' reporting rules (merges, launches, closures, decisions needed, security reports), a few lines with every PR or issue number as a Markdown link. Send nothing on a quiet run.
