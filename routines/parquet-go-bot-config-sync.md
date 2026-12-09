# parquet-go bot config sync

Routine id: `parquet-go-bot-config-sync`

## Trigger

Every Friday around 10:00 AM America/Los_Angeles (may run up to 15 min early or 15 min late)

```
CRON_TZ=America/Los_Angeles 0 10 * * 5
```

Timing: flexible, earlyMinutes 15, lateMinutes 15.

Delivers to: the user in this chat.

## Workflow

```mermaid
flowchart TD
    T["Trigger: every Friday, 10:00 AM PT"] --> A["1. Apply merged changes: PRs on parquet-go/bot<br/>merged since last run. Update live skills and<br/>routine prompts, fill in placeholders"]
    A --> B["2. Detect drift: compare live parquet-go routines<br/>and skills with repo main, after genericizing"]
    B --> C["3. Read parquet-go memory, find lasting rules<br/>not yet in a skill, routine or process doc"]
    C --> D["4. Redraw Mermaid diagrams for changed docs,<br/>render with mermaid-cli to check they parse"]
    D --> E{"Steps 2-4 produced changes?"}
    E -->|no| R{"Merged PR applied<br/>this run?"}
    E -->|yes| F{"Open sync PR from<br/>an earlier run?"}
    F -->|yes| F1["Update that PR"]
    F -->|no| F2["Open one PR on parquet-go/bot<br/>from a new branch"]
    F1 --> M["The maintainer reviews and merges"]
    F2 --> M
    M -.->|"next run: step 1"| A
    R -->|yes| RP["Report to the maintainer: link<br/>and one line per change"]
    R -->|no| Q["Send nothing"]
    F1 --> RP
    F2 --> RP
```

## Prompt

Weekly sync between my live configuration and the public repo github.com/parquet-go/bot (the maintainer's idea, Dec 9 2026). That repo open-sources how I maintain parquet-go, written as a reusable template: skills/ (my parquet-go skills, under generic names), routines/<id>.md (each parquet-go routine's trigger, a Mermaid workflow diagram and its saved prompt), process/ (agent rules, labels, release process, workflow diagrams) and a README with an overview diagram. My memory itself never goes in the repo. Instead, durable rules that live only in memory get promoted into the right skill or routine prompt, so they're versioned and public. The maintainer reviews every change: I only ever open PRs on parquet-go/bot and never push to its main or merge them.

Template conventions. The repo never names the maintainer. It says "the maintainer" (or "the owner"), and uses placeholders like <maintainer GitHub login>, <maintainer X handle> and "the maintainer's Gmail". Skill names map from repo to live like this: maintainer-voice is maintainer-voice-achille-roussel, public-api-design-review is public-api-design-review-achille-roussel, and release-announcement-on-x is release-announcement-on-x-achille-roussel, unless the live skills have been renamed to match. Translate both ways: genericize when exporting, and fill in the real values when applying to live config.

Each run:
1. Apply merged changes. Look for PRs on parquet-go/bot merged since the last run (state in /workspace/bot-sync/state.json; create it if missing). For each merged PR, update my live config to match the repo's main, with the placeholders filled in: skills via UpdateSkill (load the skill-authoring skill first), routine prompts via UpdateRoutine action "update" (read each with "get" first, change only the prompt, never the trigger or schedule unless the PR explicitly changed it). Record what was applied.
2. Detect drift. Compare each live parquet-go routine's saved prompt (UpdateRoutine "get" on every routine whose name starts with "parquet-go") and each parquet-go skill in my skills folder against the repo's main, after genericizing. Edits made in chat since the last sync count as drift to export.
3. Find rules to promote. Read my parquet-go memory (RecallMemory: the parquet-go workstream and organization files, and behavior facts mentioning parquet-go, bitpack or jsonlite). For each lasting rule or preference about how I maintain the project that isn't already expressed in a skill, routine prompt or process doc, decide where it belongs (the routine it governs, a shared process doc, or a skill) and write the change. Skip one-off decisions, per-PR status, open questions and anything already covered.
4. Keep diagrams true. For every routine or process doc that changed in steps 2 or 3, redraw its Mermaid diagram so it matches the new text, and update the README overview if routines were added, removed or rewired. Render each changed diagram with mermaid-cli (npx -y @mermaid-js/mermaid-cli) to check that it parses.
5. If steps 2–4 produced changes, open one PR on parquet-go/bot from a new branch with all of them, in the maintainer's plain voice: a short description with one line per change and the memory fact or chat edit it came from (paraphrased, no private details). If an open sync PR from an earlier run exists, update it instead of opening another.
Redactions (always, grep before pushing): no personal names of the maintainer, no personal email addresses, no GHSA or CVE ids, no cloud agent ids, no reporter names or details of private security reports, no secrets, nothing about the maintainer's life outside parquet-go. Generic security policy (private triage, fix crashes in neutral public PRs, never disclose before an advisory) is fine.

Report to the maintainer in this Grok Bot chat only when a sync PR was opened or updated (link and one line per change) or when a merged PR was applied to my live config. Send nothing on a run with no changes.
