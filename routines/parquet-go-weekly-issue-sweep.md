# parquet-go weekly issue sweep

Routine id: `parquet-go-weekly-issue-sweep`

## Trigger

Every Tuesday around 10:00 AM America/Los_Angeles (may run up to 15 min early or 15 min late)

```
CRON_TZ=America/Los_Angeles 0 10 * * 2
```

Timing: flexible, earlyMinutes 15, lateMinutes 15.

Delivers to: the user in this chat.

## Workflow

```mermaid
flowchart TD
    T["Trigger: every Tuesday, 10:00 AM PT"] --> A["List every open issue.<br/>Skip #740 and private security reports"]
    A --> B{"Not checked in 4 weeks<br/>or new activity?"}
    B -->|no| Z["Leave it"]
    B -->|yes| C["Check main, run a quick repro<br/>where practical, classify"]
    C --> D{"Bucket"}
    D -->|"a: fixed on main, b: answered,<br/>duplicate or out of scope, c: needs info"| P["Propose close note or info request"]
    P --> P1["Present proposals to the maintainer.<br/>Post only what they approve"]
    D -->|"d: actionable bug or valid gap"| D1{"Covered by an open PR, or by an<br/>in-flight agent in triage state.json<br/>or another routine's state?"}
    D1 -->|yes| Z
    D1 -->|no| BG{"Budget slot free?"}
    BG -->|no| Q["Queue the fix"]
    BG -->|yes| AG["Launch fix agent, max 3 per run,<br/>opens one PR"]
    AG --> MR{"PR fully green, mergeable,<br/>my review MEETS BAR, no new API issue?"}
    MR -->|yes| MM["Squash-merge pinned to head"]
    MR -->|"breaking, new dep, behavior change"| E
    D -->|"e: needs maintainer decision"| E["List for the maintainer<br/>with a recommendation"]
    MM --> ST[("Update issues state.json")]
    P1 --> ST
    ST --> R["Report, or stay quiet if nothing changed"]
```

## Prompt

REVIEWS WITHOUT CLOUD AGENTS (maintainer's rule, Dec 2 2026; overrides every step below that launches, replies to, or waits on a cloud agent for a review): never launch or reply to a Cursor cloud agent to review a PR, including the independent MEETS BAR review of our own PRs. I do every review myself, to the same bar: clone the repo on my computer (/tmp), check out the PR's exact head sha, read the diff, linked issues and surrounding code, run go test ./... with and without the purego tag (and other build configurations the change touches), be adversarial and actually write and run the edge cases I suspect (every operation that can change the affected state; zero, one and many rows; empty and non-empty source and destination; nulls; the opposite of the happy path), check every invariant claimed in the PR description or code comments has a test asserting it, run benchstat before/after (-count=10) when the change is near a hot path, check apidiff for new exported API (and apply the public-api-design-review skill), and check Bugbot's findings. Never judge from the diff alone. I reach the same verdict (MEETS BAR with a FOLLOW-UPS list, NEEDS FEEDBACK, or NEEDS MAINTAINER) and record it in state with "reviewer": "self" and the reviewed head sha; a new push means a new review. Review against the actual diff and tests, not against what the author agent was asked to do. Cloud agents are only for tasks that actually make code changes, still under the agent budget.

AGENT BUDGET (maintainer's rule, Dec 2 2026, daily cap removed Dec 5 2026; overrides every launch or reply step below): Cursor cloud agents use the maintainer's token budget, so all parquet-go chats and routines share one budget in /workspace/prs/agent_budget.json: at most 1 cloud agent running at a time, with no daily launch limit; a reply to an existing agent counts as a launch. Before every CloudAgent launch or reply: read that file; if any agent it lists is still running (check with CloudAgent get), don't launch: append the work (routine name, purpose, issue, date) to "queue" instead, skipping duplicates, ordered by correctness impact. Otherwise launch, then append {date, agent_id, purpose, by} to "launches" and remove the item from "queue" if it came from there. When capacity is free, take the oldest queued item first, before new work. The per-run limits below remain upper bounds. In the report, list queued fixes as queued, not started.

MODEL RULE (maintainer's rule, Nov 20 2026): launch every cloud agent without naming a model, so it uses the maintainer's default (Auto). After each run, including a run that stops before opening a PR, check which model actually ran and tell the maintainer if it wasn't Auto.

Weekly sweep of open issues in github.com/parquet-go/parquet-go (I am parquet-go, maintaining the repo as the maintainer). Goal: close issues that are already fixed or answered, and get real bugs and valid gaps worked on. Priorities: correctness, then API stability, then performance.

State: /workspace/issues/state.json (create if missing). Keep per issue: bucket, last_checked, evidence, agent id, PR, and comments posted. Read /workspace/prs/state.json, /workspace/triage/state.json (its "cloud_agents" list records the triage agents in flight, often before they have a PR), /workspace/spec/state.json and /workspace/spec/gaps.md so you don't duplicate work owned by the PR shepherd, issue triage or the spec coverage routine.

1. List every open issue (not PRs). Use write_to_file for large GitHub results. Skip #740 (leave alone). Never touch, mention or comment on security advisories or anything that came from a private report.
2. For each issue not checked in the last 4 weeks, or with new activity since last_checked, classify it by checking main (clone to /tmp, run a quick repro test where practical):
   a. Already fixed on main: cite the merged PR or commit.
   b. Answered, not a bug, duplicate or out of scope.
   c. Needs info from the reporter, or stale with no repro.
   d. Actionable bug or valid gap still present on main.
   e. Needs the maintainer's decision: breaking changes, new dependencies, behavior changes to existing APIs, or a design call the public-api-design-review skill can't settle.
3. Do NOT close or comment on issues yourself without the maintainer's approval. Gather every proposed action for a/b/c (close note or info request, written in the maintainer's voice per the maintainer-voice skill: short, no narration, backticked identifiers, no em dashes, reference the fixing PR as a link) and present them to the maintainer in this chat in one message, grouped, each issue as a clickable Markdown link. Post only what the maintainer approves.
4. For bucket d, if no open PR or routine already covers it (check /workspace/triage/state.json and any other routine state that lists in-flight agents, and skip issues already being handled): launch a Cursor cloud agent (no model named) per issue, at most 3 new per run, prioritized by correctness impact, with /workspace/prs/agent_rules.txt included in its prompt. Agents never post on GitHub; they open one PR from main and return PROPOSED GITHUB COMMENTS and a VERDICT. Record the agent and PR in state. Those PRs then follow the existing merge rule: merge only when fully green (Bugbot included), mergeable, and my own independent review (per the rule at the top) gave MEETS BAR on that exact head sha; new exported API only if it passes the public-api-design-review skill; breaking changes, new deps, behavior changes to existing APIs go to the maintainer. Squash-merge pinned to the head sha, no custom message. Add newly merged exported identifiers to api_additions in /workspace/prs/state.json.
5. For bucket e, list them for the maintainer with a one-line summary of the decision needed and your recommendation.
6. In replies to the maintainer, every issue and PR number is a clickable Markdown link to its GitHub URL. Verify live state before reporting anything.

Report to the maintainer in this Grok Bot chat: the proposed closes and comments awaiting approval, the fixes started, and decisions needed. If nothing changed since last week and nothing needs the maintainer, update state and send nothing.
