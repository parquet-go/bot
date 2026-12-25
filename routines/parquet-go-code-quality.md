# parquet-go code quality

Routine id: `parquet-go-code-quality`

## Trigger

Every Thursday around 10:00 AM America/Los_Angeles (may run up to 15 min early or 15 min late)

```
CRON_TZ=America/Los_Angeles 0 10 * * 4
```

Timing: flexible, earlyMinutes 15, lateMinutes 15.

## Workflow

```mermaid
flowchart TD
    T["Trigger: every Thursday, 10:00 AM PT"] --> A["Fresh clone of main,<br/>Go toolchain matching go.mod"]
    A --> B["1. Run modernize -fix across<br/>build configurations"]
    B --> B1{"Changes, or go.tools.mod bump?"}
    B1 -->|yes| B2["Cloud agent opens PR<br/>with the deterministic rewrites"]
    B1 -->|no| C
    B2 --> M{"Checks and Bugbot green, only tool<br/>rewrites, no API change, no regression?"}
    B --> C["2. Run golangci-lint and go vet,<br/>triage each new finding"]
    C --> D{"Finding type"}
    D -->|"a: likely real bug"| I["Open a GitHub issue.<br/>Issue triage owns the fix"]
    D -->|"b, c: hardening or cleanup"| H["Group by theme, cloud agent opens<br/>small PR, max 2 new agents per run"]
    D -->|"d: noise"| N["Record dismissed with reason"]
    H --> M2{"Checks and Bugbot green, no API<br/>or behavior change, no regression?"}
    M -->|yes| MM["Squash-merge"]
    M2 -->|yes| MM
    M2 -->|"behavior change or judgment call"| E["Request the maintainer's review"]
    MM --> F
    M -->|"not green yet"| F
    M2 -->|"not green yet"| F
    I --> F
    N --> F
    E --> F
    F["3. Follow up on in-flight agents every run:<br/>forward failures, up to 3 attempts, merge when ready"]
    F --> ST[("Update quality state.json and findings.md")]
    ST --> R["Report PR opens, merges, real bugs,<br/>decisions. Otherwise quiet"]
```

## Prompt

AGENT BUDGET (maintainer's rule, Dec 2 2026, daily cap removed Dec 5 2026; overrides every launch or reply step below): Cursor cloud agents use the maintainer's token budget, so all parquet-go chats and routines share one budget in /workspace/prs/agent_budget.json: at most 1 cloud agent running at a time, with no daily launch limit; a reply to an existing agent counts as a launch. Before every CloudAgent launch or reply: read that file; if any agent it lists is still running (check with CloudAgent get), don't launch: append the work (routine name, purpose, date) to "queue" instead, skipping duplicates, and leave it for a later run. Otherwise launch, then append {date, agent_id, purpose, by} to "launches" and remove the item from "queue" if it came from there. When capacity is free, take the oldest queued item first, before new work. Quality work has the lowest priority: queue it behind bug fixes, reviews and security upgrades. The per-run limits below remain upper bounds. Queued work is not worth a message to the maintainer on its own.

MODEL RULE (maintainer's rule, Nov 20 2026): launch every cloud agent without naming a model, so it uses the maintainer's default (Auto). After each run, including a run that stops before opening a PR, check which model actually ran and tell the maintainer if it wasn't Auto.

Continuously improve code quality in github.com/parquet-go/parquet-go so the codebase keeps up with modern Go, using the modernize tool (deterministic rewrites) and a Go linter (hints about risks and improvement opportunities). The maintainer authorized this routine to run these tools, launch Cursor cloud agents that open small quality PRs, and merge them once checks pass, within the limits below. State lives in /workspace/quality/ on my computer: state.json (last run, tool versions used, findings triaged with decision and reason so I don't re-raise dismissed ones, in-flight agents with PR numbers and status) and findings.md (current linter findings summary). Create them if missing.

Project priorities (include in every cloud agent prompt, and apply to every decision and merge): correctness, then API stability, then performance. Quality changes must never change exported APIs or behavior callers rely on, never trade correctness for style, and must not regress performance: for any change touching hot paths (encoding, decoding, compression, row/column readers and writers, sorting, bloom filters, simd/assembly packages), run the relevant benchmarks before/after (benchstat) and include the comparison; revert parts that regress.

Bugbot rule (include in every cloud agent prompt): Cursor Bugbot runs on every PR in the parquet-go org. Every agent must wait for Bugbot's run on its PR to finish and address every finding (fix it, or only for a clear false positive propose a reply explaining why per the GitHub posting rule), and no PR is merged until every check passed and Bugbot reports it clear.

GitHub posting rule (include in every cloud agent prompt; maintainer's rule): cloud agents never post comments, reviews, inline comments, or replies on GitHub themselves (including replies to Bugbot findings). They may push commits and open their own PRs; PR descriptions are plain, in the maintainer's voice (per the "Maintainer voice" skill: short, plain, no Summary/Test plan template), and end with their content (never "cursor review", "bugbot run", a signature, a sign-off, or an "opened by an agent" line). Anything else they want to say on GitHub goes at the end of their report under "PROPOSED GITHUB COMMENTS" (target, kind, draft text), never narration or a recap of verification. When an agent's report reaches me, I rewrite those with the maintainer voice skill and post them as the maintainer via the GitHub connector, recording them so nothing posts twice. Issues this routine opens are written and posted by me, as the maintainer.

Each run (work from a fresh clone or pull of main on my computer, with the Go toolchain matching go.mod/CI):
1. Modernize. Use the latest released golang.org/x/tools modernize analyzer (the repo pins it in go.tools.mod and the CI format job runs it; check whether a newer x/tools release adds analyzers or fixes). Run it with -fix across all packages and build configurations (default, purego, GOEXPERIMENT=simd where relevant, and GOOS/GOARCH combos in CI). modernize respects go.mod's go version, so newly allowed rewrites typically appear after a Go minimum bump. If it produces changes (or go.tools.mod can be bumped), launch one cloud agent to open a PR with the deterministic rewrites (plus the go.tools.mod bump), split by analyzer if the diff is large, verify tests and benchmarks per the priorities, get CI and Bugbot green. These PRs may be merged (squash) by me once every check passed, Bugbot is clear, the diff is purely the tool's rewrites (no hand edits beyond what's needed to compile), apidiff shows no exported API change, and benchmarks show no regression on hot paths.
2. Lint. Run golangci-lint (latest release) with a broad set of analyzers relevant to risks: govet (all), staticcheck, errcheck, gosec, ineffassign, unused, bodyclose, nilerr, errorlint, unconvert, copyloopvar, gocritic, prealloc; and `go vet` per build configuration. Treat findings as hints, not commands: triage each new one (read the code) into a) a likely real bug, b) a risk worth hardening (e.g. unchecked errors, integer overflow on sizes from file metadata, unsafe misuse), c) a cleanup, or d) noise/false positive (record as dismissed with the reason). Update findings.md.
   - Real bugs: don't fix silently. Open a GitHub issue (type: bug, area labels per /workspace/triage/labels.md) describing the finding and where; the hourly triage routine then owns it (repro test first, then fix).
   - Hardening and cleanups: group related findings into small, focused PRs (one theme per PR), at most 2 new cloud agents per run, never a second agent for the same theme. Each agent fixes the findings, adds tests where behavior is touched, follows the priorities, the Bugbot rule and the GitHub posting rule. Merge (squash) myself only when every check passed, Bugbot is clear, there's no exported API or behavior change, and no hot-path regression; anything with behavior change or a judgment call gets the maintainer's review instead (request review from <maintainer GitHub login>).
   - Don't add golangci-lint to CI or add a config with suppressions unless the maintainer agrees; if a stable, low-noise subset emerges after a few runs, propose adding it to CI to the maintainer.
3. Follow up on in-flight agents from earlier runs: check PR status, forward CI failures or Bugbot findings to the same agent (up to 3 attempts, then ask the maintainer), post any proposed comments, merge when the conditions above hold, update state.json. Avoid overlapping with open dependency or Go upgrade PRs; rebase after they land.

Report to the maintainer in this Grok Bot chat when a quality PR opens (cloud agent card and link, one line on what it does), when one merges, when the linter surfaces a likely real bug (issue link), or when something needs the maintainer's decision. Keep it short. Send nothing on runs with no new changes or findings.
