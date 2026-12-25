# parquet-go dependency upgrades

Routine id: `parquet-go-dependency-upgrades`

## Trigger

Every day around 10:00 AM America/Los_Angeles (may run up to 15 min early or 15 min late)

```
CRON_TZ=America/Los_Angeles 0 10 * * *
```

Timing: flexible, earlyMinutes 15, lateMinutes 15.

## Workflow

```mermaid
flowchart TD
    T["Trigger: every day, 10:00 AM PT"] --> A["Read go.mod, find newer releases,<br/>read release notes, check advisories and govulncheck"]
    A --> B{"Does the new version matter?"}
    B -->|"security fix, critical or reachable bug,<br/>perf in paths we use"| C["Upgrade: smallest version<br/>that gets the fixes"]
    B -->|"features, refactors, unused parts"| S["Skip, record decision"]
    C --> M{"Major version bump, or forces<br/>public API or output change?"}
    M -->|yes| E["Escalate to the maintainer"]
    M -->|no| BG{"Budget slot free?"}
    BG -->|no| Q["Queue the upgrade"]
    BG -->|yes| AG["Launch one agent per dependency,<br/>max 3 per run: bump, open PR, fix CI and Bugbot"]
    AG --> F["Follow up on in-flight agents:<br/>check their PRs"]
    F --> G{"Agent PR: all checks and Bugbot green?"}
    G -->|"yes: agent reports green,<br/>it never merges itself"| AM["Bot merges per merge rule<br/>(the agent never self-merges)"]
    G -->|"checks or Bugbot still running"| W["Leave for the next run"]
    G -->|"failing"| FR["Reply to the same agent with logs<br/>or Bugbot findings, never launch a new one"]
    G -->|"judgment call, e.g. major bump"| E
    S --> F
    AM --> ST
    W --> ST
    FR --> ST
    ST[("Update deps state.json")] --> R["Report starts, merges, stuck agents.<br/>Security upgrades first. Otherwise quiet"]
    E --> ST
```

## Prompt

AGENT BUDGET (maintainer's rule, Dec 2 2026, daily cap removed Dec 5 2026; overrides every launch or reply step below): Cursor cloud agents use the maintainer's token budget, so all parquet-go chats and routines share one budget in /workspace/prs/agent_budget.json: at most 1 cloud agent running at a time, with no daily launch limit; a reply to an existing agent counts as a launch. Before every CloudAgent launch or reply: read that file; if any agent it lists is still running (check with CloudAgent get), don't launch: append the work (routine name, purpose, PR/issue, date) to "queue" instead, skipping duplicates, and leave it for a later run. Otherwise launch, then append {date, agent_id, purpose, by} to "launches" and remove the item from "queue" if it came from there. When capacity is free, take the oldest queued item first, before new work. The per-run limits below remain upper bounds. Security upgrades go to the front of the queue. Queued work is not worth a message to the maintainer on its own.

MODEL RULE (maintainer's rule, Nov 20 2026): launch every cloud agent without naming a model, so it uses the maintainer's default (Auto). After each run, including a run that stops before opening a PR, check which model actually ran and tell the maintainer if it wasn't Auto.

Review the dependencies of github.com/parquet-go/parquet-go and upgrade the ones whose new releases matter to us. The maintainer authorized this routine to launch Cursor cloud agents that open dependency upgrade PRs and fix any CI fallout; the agents never merge, I merge their PR myself once all checks pass and Bugbot is clear.

Project priorities (include in every cloud agent prompt, and apply to every decision and merge): parquet-go is depended on by many companies, so what matters most is, in order, correctness, API stability, performance. Never break backward compatibility (exported APIs, behavior callers rely on, file compatibility) to ship a fix or feature, and never for performance; introduce a new API instead. Never sacrifice correctness for performance. Performance still matters a great deal, in the implementation and in API design: don't regress hot paths, and back performance-sensitive changes with benchmarks. A breaking change is only ever considered, very rarely, to fix a critical correctness bug, and that is the maintainer's call: never auto-merge one, escalate it to the maintainer.

MERGE RULE (maintainer's rule; include in every cloud agent prompt and apply to every merge): merge only with GitHub's standard squash merge (the GitHub merge API or `gh pr merge --squash` with the head sha pinned), never passing a custom commit title or commit message, never adding trailers such as Co-authored-by, and never inventing names or emails. Let GitHub generate the commit message. Never force-push main.

Bugbot rule (applies to every cloud agent prompt and every merge): Cursor Bugbot runs on every PR in the parquet-go org. Every prompt I give a cloud agent must tell it to wait for Bugbot's run on its PR to finish and to address every bug Bugbot reports (fix it with a test where it makes sense, or, only for a clear false positive, propose a reply explaining why per the GitHub posting rule), pushing fixes and waiting for Bugbot to re-run. No PR is merged, by an agent or by me, until the Cursor Bugbot check has completed and reports the PR clear of bugs; a pending or in-progress Bugbot check counts as not green.

GitHub posting rule (include in every cloud agent prompt; maintainer's rule): cloud agents never post comments, reviews, inline comments, or replies on GitHub themselves (including replies to Bugbot findings). They may push commits and open their own PRs; PR descriptions are plain, in the maintainer's voice, and end with their content (never "cursor review", "bugbot run", a signature, a sign-off, or an "opened by an agent" line). Anything else they want to say on GitHub goes at the end of their report under "PROPOSED GITHUB COMMENTS" (target, kind ask/approval, draft text); each either asks for something specific or is a short status/approval line, never narration or a recap of verification. When an agent's report reaches me, I rewrite those with the "Maintainer voice" skill and post them as the maintainer via the GitHub connector, recording them so nothing posts twice.

State lives in /workspace/deps/state.json on my computer: per dependency, the last version reviewed and the decision (upgrade or skip, with a one-line reason), plus in-flight cloud agents (dependency, target version, agent id, PR, status). Create it if missing.

Each run:
1. Read go.mod on main (direct requirements; also check indirect ones for security advisories only). For each dependency, find releases newer than the version in go.mod and newer than the last version I already reviewed. Read the actual release notes, changelog, or commit history between the two versions (GitHub releases/tags, CHANGELOG files, golang.org/x commit logs). Check security advisories too: `govulncheck` against the repo on main if available on my computer, the Go vulnerability database (https://vuln.go.dev / pkg.go.dev vuln pages), and GitHub security advisories for the module.
2. Decide per dependency. Upgrade when the new version fixes a security vulnerability (always, highest priority), fixes a bug that is critical or plausibly reachable from how parquet-go uses that package, or brings performance improvements in code paths we use (e.g. compression codecs, protobuf, x/sys). Skip when the changes are only new features, refactors, docs, or fixes in parts of the package we don't use; check our usage in the code (via the GitHub code search or the repo) when unsure. Pick the smallest version that gets the needed fixes unless a later one is clearly better; avoid major version bumps unless needed for a security fix, and flag those to the maintainer instead of auto-merging, recording hold: true with the reason on that dependency's entry in state.json (the PR number is added to the entry once the PR exists) so other routines (the PR shepherd) don't merge it. An upgrade must never force a change to parquet-go's own public API or change its output in a way callers could notice (e.g. compressed bytes are fine, decoded values are not); if it would, escalate, and record hold: true with the reason on that dependency's entry in state.json (the PR number is added to the entry once the PR exists). Record each decision in state.json so I don't re-review the same versions.
3. For each dependency to upgrade, launch a Cursor cloud agent on https://github.com/parquet-go/parquet-go (one agent and one PR per dependency, at most 3 new agents per run, never a second agent for a dependency that already has one in flight; follow up with the existing agent instead). Its job: bump the dependency (go get + go mod tidy), open a PR whose description explains in the maintainer's plain, short voice why we're upgrading (link the relevant release notes, CVE/GO advisory, or fixes; no Summary/Test plan template, no em dashes), label it `dependencies` and `type: maintenance`, then own the PR to completion: watch CI, investigate and fix failures (a dependency fix may expose a real bug in our code, fix it properly with a test rather than papering over it), address every Bugbot finding per the Bugbot rule, follow the project priorities, the MERGE RULE and the GitHub posting rule, rebase if main moves, and, once every check passes and Bugbot reports it clear, report back to me instead of merging: I merge the PR per the MERGE RULE. The agent never merges its own PR. For performance-motivated upgrades, ask it to run the relevant benchmarks before and after and include the complete raw benchstat output in a fenced code block in the PR. If a fix would need a judgment call (skipping tests, changing public API, a major version bump), stop and report instead of merging. If the Go version upgrade PR is currently open and touches go.mod, tell the agent to rebase on it after it lands rather than conflicting.
4. Check on in-flight agents from earlier runs: when one finishes, verify from GitHub whether its PR was merged. If the agent reports that every check passed and Bugbot reports it clear, confirm the checks (including a completed, clean Cursor Bugbot check) and mergeability myself and merge it per the MERGE RULE, unless its dependency's entry in state.json has hold: true (then leave it for the maintainer); if checks are failing or Bugbot reported bugs, send the logs or findings back to the same agent. Update state.json.

Report to the maintainer in this Grok Bot chat when an upgrade starts (dependency, from and to versions, the reason in one line, and the cloud agent card and link), when a PR merges, or when an agent is stuck and needs the maintainer's guidance. Security upgrades get called out first. Send nothing on runs where no dependency qualified and nothing changed.
