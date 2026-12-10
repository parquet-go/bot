# Workflows

Diagrams of the main processes the routines share. Each routine file in `routines/` has its own workflow diagram.

## PR review and merge bar

Reviews are done by the bot itself, never by a cloud agent. The bot checks out the exact head, runs the tests with and without the purego tag, writes and runs edge cases, checks invariants, runs benchstat near hot paths, runs apidiff and checks Bugbot. It reaches one of three verdicts: MEETS BAR, NEEDS FEEDBACK or NEEDS MAINTAINER. Contributor PRs get a short approval right before the merge. Our own PRs merge without an approval review, after an independent review when they qualify. See `review_rule_block.txt`.

```mermaid
flowchart TD
    PR["Pull request"] --> O{"Who opened it?"}
    O -->|"contributor"| CR["I review it myself on the exact head:<br/>checkout, tests with and without purego,<br/>edge cases, invariants, benchstat, apidiff, Bugbot"]
    O -->|"our own PR (agent or chat)"| OR{"Qualifies for independent review?<br/>(behavior, state, encoding, writer)"}
    OR -->|"exempt: docs, CI, deps, Go upgrade"| G3
    OR -->|yes| IR["Independent review by me,<br/>not by the agent that wrote it"]
    IR --> G2{"Verdict MEETS BAR<br/>on that exact head?"}
    CR --> V{"Verdict"}
    V -->|"NEEDS FEEDBACK"| FB["Specific feedback to the contributor"]
    V -->|"NEEDS MAINTAINER"| E["Escalate to the maintainer"]
    V -->|"MEETS BAR"| BT{"Bugbot check on current head?"}
    BT -->|none| BT0["Comment 'bugbot run' if no Bugbot check<br/>on head (standalone, once per head sha,<br/>fork diff checked first)"]
    BT0 --> BT1["Wait for Bugbot on this head"]
    BT1 --> BG
    BT -->|"fork diff touches workflows,<br/>secrets or build scripts"| BTX["Don't trigger Bugbot.<br/>Tell the maintainer"]
    BT -->|exists| BG{"Completed and clean<br/>Bugbot check?"}
    BG -->|"running"| W
    BG -->|"reports bugs"| FP{"Only clear false positives,<br/>recorded in state.json?"}
    FP -->|yes| G1
    FP -->|"no: real findings"| W
    BG -->|"completed and clean"| G1{"All checks green, mergeable, no hold?"}
    G2 -->|no| FX["Send findings to the author agent,<br/>re-review the new head"]
    G2 -->|yes| G3{"All checks green incl. Bugbot,<br/>mergeable, no hold, no breaking change?"}
    G1 -->|no| W["Wait for checks or contributor"]
    G1 -->|yes| AP{"New exported API?"}
    G3 -->|no| W2["Wait, or escalate if breaking"]
    G3 -->|yes| M2["Squash-merge pinned to head,<br/>no approval review"]
    AP -->|"yes, passes API design review"| APP["Short approval, squash-merge pinned to head"]
    AP -->|"no"| APP
    AP -->|"design call the skill can't settle,<br/>breaking change, new dependency"| E
    APP --> FU["Minor adjustments go to<br/>our own follow-up PR after merge"]
    APP --> AD[("Record new exported identifiers<br/>in api_additions")]
    M2 --> AD
```

## Cloud agent lifecycle

Cloud agents only do work that changes code. At most one runs at a time, shared by all routines, and work that finds no free slot is queued in the agent budget file. Agents never post on GitHub: they return proposed comments and a verdict, and the bot posts and merges. See `agent_rules.txt`.

```mermaid
flowchart TD
    N["Routine or chat needs code work:<br/>fix, follow-up PR, conflicts, upgrade, release"] --> B{"Budget: is a cloud agent<br/>already running?"}
    B -->|yes| Q[("Append to queue in agent_budget.json,<br/>skip duplicates")]
    Q --> B
    B -->|no| L["Launch, or reply to existing agent<br/>(a reply counts as a launch)"]
    L --> LG[("Log launch in agent_budget.json")]
    LG --> W["Agent works on a new branch from main,<br/>tests, edge cases, benchmarks"]
    W --> API{"Fix needs new exported API?"}
    API -->|yes| ST["Stop and report instead of opening a PR"]
    API -->|no| PR["Open one PR, wait for CI and Bugbot"]
    PR --> RP["Final report: PR URL, results, INVARIANTS,<br/>PROPOSED GITHUB COMMENTS, VERDICT"]
    RP --> RV["The bot reviews the PR itself.<br/>Cloud agents never review"]
    RV --> PC["Bot rewrites proposed comments<br/>in the maintainer's voice and posts them"]
    RV --> MG{"Meets the merge bar?"}
    MG -->|yes| M["Bot merges, pinned to head.<br/>Agent never self-merges"]
    MG -->|no| RP2["Reply to the agent with findings"]
    RP2 --> W
```

## Release process

The weekly release routine decides patch or minor with apidiff, gets the maintainer's review of new public APIs before a minor bump, and launches one release agent that pushes the tag. See `process.md`.

```mermaid
flowchart TD
    T["Weekly release routine"] --> A["Find last tag, list PRs merged since"]
    A --> B{"User-relevant changes?"}
    B -->|no| X["Skip the week"]
    B -->|yes| C{"Main's head CI green?"}
    C -->|no| C1["Don't tag a red commit"]
    C -->|yes| D["apidiff matrix across build configurations,<br/>gorelease cross-check, breaking change labels"]
    D --> E{"Exported API changed?"}
    E -->|"none"| P["Patch"]
    E -->|"additive"| M["Minor: maintainer reviews<br/>new public APIs first"]
    E -->|"incompatible"| E1["Stop, ask the maintainer"]
    M --> M1["Ask the maintainer to review the new APIs,<br/>record the ask in state.json"]
    M1 --> M2{"Approved?"}
    M2 -->|"no answer yet"| M3["Don't tag. Re-ask at most once a week,<br/>keep checking each run"]
    M2 -->|"asks for changes"| M4["Cloud agent opens our own PR,<br/>ask again once merged"]
    M2 -->|yes| AG
    P --> AG["Release cloud agent"]
    AG --> RY{"release.yml categories<br/>match labels?"}
    RY -->|no| RY1["Open PR fixing them, merge it first"]
    RY1 --> RY2{"Fix PR merged and<br/>main's new head green?"}
    RY2 -->|"no: fix still in progress"| RY3["Wait: no tag this run"]
    RY2 -->|yes| RY4["Confirm the new head, re-run<br/>the API diff to double-check the bump"]
    RY4 --> TG
    RY -->|yes| TG["Push lightweight tag vX.Y.Z on tested commit"]
    TG --> REL["Releases workflow creates GitHub release<br/>with generated notes"]
    REL --> NT["Add hand-written intro if breaking changes<br/>or notable headline"]
    NT --> XP["Draft X post, maintainer presses Post"]
    TG -.->|"went wrong"| BAD["Never delete or move a tag.<br/>Report back"]
```
