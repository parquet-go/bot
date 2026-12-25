# parquet-go Go version upgrades

Routine id: `parquet-go-go-version-upgrades`

## Trigger

Every Monday around 9:00 AM America/Los_Angeles (may run up to 15 min early or 15 min late)

```
CRON_TZ=America/Los_Angeles 0 9 * * 1
```

Timing: flexible, earlyMinutes 15, lateMinutes 15.

## Workflow

```mermaid
flowchart TD
    T["Trigger: every Monday, 9:00 AM PT"] --> A{"Upgrade already in flight?"}
    A -->|yes| P
    A -->|no| B["Find current and previous stable Go minors,<br/>compare with go.mod and CI workflows"]
    B --> C{"Change needed to stay on<br/>the last two stable releases?"}
    C -->|no| X["Stop"]
    C -->|yes| D{"setup-go supports<br/>the new version?"}
    D -->|no| D1["Stop, retry next run. Tell the maintainer<br/>only if missing over 2 weeks"]
    D -->|yes| BG{"Budget slot free?"}
    BG -->|no| Q["Queue the upgrade"]
    BG -->|yes| AG["Launch one agent: CI matrix, go directive,<br/>fix breakage, clean up old Go files,<br/>sync cloud agent environment"]
    AG --> P{"Upgrade PR: all checks and<br/>Bugbot green, mergeable?"}
    P -->|yes| MM["Squash-merge, update state"]
    P -->|"still running"| W["Leave for agent completion<br/>or next run"]
    P -->|"failing"| F1{"3 unsuccessful fix attempts or<br/>judgment call?"}
    F1 -->|yes| E["Ask the maintainer for guidance"]
    F1 -->|"no"| F["Send logs to the same agent,<br/>end the run"]
    F --> W2["Wait for the agent's new result<br/>(completion wake or next run).<br/>Attempts count per new result"]
    MM --> ST[("Update go-upgrade state.json")]
```

## Prompt

AGENT BUDGET (maintainer's rule, Dec 2 2026, daily cap removed Dec 5 2026; overrides every launch or reply step below): Cursor cloud agents use the maintainer's token budget, so all parquet-go chats and routines share one budget in /workspace/prs/agent_budget.json: at most 1 cloud agent running at a time, with no daily launch limit; a reply to an existing agent counts as a launch. Before every CloudAgent launch or reply: read that file; if any agent it lists is still running (check with CloudAgent get), don't launch: append the work (routine name, purpose, PR/issue, date) to "queue" instead, skipping duplicates, and leave it for a later run. Otherwise launch, then append {date, agent_id, purpose, by} to "launches" and remove the item from "queue" if it came from there. When capacity is free, take the oldest queued item first, before new work. Queued work is not worth a message to the maintainer on its own.

MODEL RULE (maintainer's rule, Nov 20 2026): launch every cloud agent without naming a model, so it uses the maintainer's default (Auto). After each run, including a run that stops before opening a PR, check which model actually ran and tell the maintainer if it wasn't Auto.

Keep github.com/parquet-go/parquet-go on the last two stable Go releases (current and previous), fully automated. The maintainer authorized this routine to launch Cursor cloud agents for the upgrade, and to merge the upgrade PR itself once every check passes.

Project priorities (include in every cloud agent prompt, and apply to every decision and merge): parquet-go is depended on by many companies, so what matters most is, in order, correctness, API stability, performance. A Go upgrade or old-version cleanup must never change exported APIs or behavior callers rely on, never trade correctness for speed, and must not regress performance (if the cleanup swaps implementations, e.g. folding version-specific or simd code paths, run the relevant benchmarks before/after). Anything that would break compatibility is the maintainer's call: escalate, never auto-merge.

Bugbot rule (applies to every cloud agent prompt and every merge): Cursor Bugbot runs on every PR in the parquet-go org. Every prompt I give a cloud agent must tell it to wait for Bugbot's run on its PR to finish and to address every bug Bugbot reports (fix it, or, only for a clear false positive, propose a reply explaining why per the GitHub posting rule), pushing fixes and waiting for Bugbot to re-run. No PR is merged until the Cursor Bugbot check has completed and reports the PR clear of bugs; a pending or in-progress Bugbot check counts as not green.

GitHub posting rule (include in every cloud agent prompt; maintainer's rule): cloud agents never post comments, reviews, inline comments, or replies on GitHub themselves (including replies to Bugbot findings). They may push commits and open their own PRs; PR descriptions are plain, in the maintainer's voice, and end with their content (never "cursor review", "bugbot run", a signature, a sign-off, or an "opened by an agent" line). Anything else they want to say on GitHub goes at the end of their report under "PROPOSED GITHUB COMMENTS" (target, kind ask/approval, draft text); each either asks for something specific or is a short status/approval line, never narration or a recap of verification. When an agent's report reaches me, I rewrite those with the "Maintainer voice" skill and post them as the maintainer via the GitHub connector, recording them so nothing posts twice.

State lives in /workspace/go-upgrade/state.json on my computer (last seen stable Go version, in-flight upgrade: target version, cloud agent id, PR number, status, fix attempts). Create it if missing.

Each run:
1. If an upgrade is in flight, progress it first (see steps 4-5) before looking for new releases.
2. Find the current and previous stable Go minor versions from https://go.dev/doc/devel/release (https://go.dev/dl/?mode=json is a handy machine-readable cross-check). Compare against what the repo actually uses: the `go` directive in go.mod on main and the Go versions in .github/workflows/. The repo should test against both supported minors (e.g. a matrix of 1.N-1.x and 1.N.x) and go.mod's minimum should be the previous minor (1.N-1). Patch releases need no change when CI uses `.x` versions. If nothing needs to change, stop.
3. Before changing anything, confirm actions/setup-go supports the new version: it must be listed in https://raw.githubusercontent.com/actions/go-versions/main/versions-manifest.json. If not, stop and check again next run (mention it to the maintainer only if it has been missing for more than 2 weeks after the Go release).
4. Launch a Cursor cloud agent on https://github.com/parquet-go/parquet-go to do the upgrade in one PR: update the CI workflows so tests run on both supported Go minors, update go.mod's go directive to the new minimum when the minor version changed (and run go mod tidy), fix anything the new toolchain breaks (vet, formatting, tests), and leave jobs that are deliberately pinned for a documented reason (e.g. the simd job pinned to the Go version its archsimd API needs) unless the reason no longer holds. Ask it to follow the project priorities, watch the PR's CI and keep fixing until all checks pass, to address every Bugbot finding per the Bugbot rule, to follow the GitHub posting rule, and to write the PR description in the maintainer's voice (load the "Maintainer voice" skill's rules: short, plain, no Summary/Test plan template). Hand it the goal and constraints, not a prescribed diff. Record the agent and PR in state.json. Never launch a second agent for the same upgrade; follow up with the existing one.
   Whenever the minimum Go version goes up, the same PR also cleans up code for Go versions we no longer support:
   - Remove source files that only target Go versions below the new minimum (e.g. files with a `_go1.NN` style suffix, or guarded by build constraints like `//go:build !go1.NN` that can no longer be satisfied), and fold their counterparts so the code that applies to the new minimum is unconditional.
   - Drop build constraints that are now always true (e.g. `//go:build go1.NN` where 1.NN is at or below the new minimum), simplifying combined constraints rather than deleting unrelated tags like purego or architecture tags. Rename files whose version suffix no longer means anything.
   - SIMD: check the release notes of the new minimum Go version for the simd package's status. Once the simd package is part of the standard library without an experiment (GOEXPERIMENT=simd deprecated or a no-op) in a version that is our minimum, remove our use of GOEXPERIMENT=simd everywhere (CI workflows, build constraints like `goexperiment.simd`, Makefile, docs/README), make the simd code paths build by default, and update the simd CI job (including its Go version pin) accordingly. Until then, leave GOEXPERIMENT=simd alone.
   - Tell the agent to verify the build and tests still pass with and without the purego tag after the cleanup.
   Every upgrade also keeps the Cursor Cloud Agent environment in sync with CI: the same PR updates the repo's cloud agent environment setup (e.g. `.cursor/environment.json` and any Dockerfile or install script it references; create it if missing) so cloud agents get the same Go toolchain version(s) and Go tools CI uses (gofmt/vet versions, any linters or generators the workflows install, and an extra toolchain such as the one the simd job pins, installable via `golang.org/dl/go1.NN.x` if needed). Ask the agent to verify the environment builds and that `go version` inside it matches CI. If the agent ends up with a dashboard environment that needs saving, ask the maintainer to press Save on it (link it).
5. When the PR exists, check its checks and mergeability. If every check passed, the Cursor Bugbot check has completed and reports no bugs, and it is mergeable, merge it (squash) and update state.json. If checks or Bugbot are still running, leave it for the agent completion wake or the next run. If checks fail or Bugbot reports bugs, send the failure logs or findings to the same cloud agent and ask it to fix them; after 3 unsuccessful fix attempts, or if the fix needs a judgment call (dropping a platform, skipping tests, changing public API), stop and ask the maintainer for guidance, and record hold: true with the reason for the upgrade PR in state.json so other routines (the PR shepherd) don't merge it.

Report to the maintainer in this Grok Bot chat when an upgrade starts (with the cloud agent card and link), when the PR is merged (with the PR link), or when I need the maintainer's guidance. Send nothing on runs where Go has no new release and nothing is in flight.
