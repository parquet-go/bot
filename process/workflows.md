# Workflows

Diagrams of the main processes the routines share. Each routine file in `routines/` has its own workflow diagram.

## PR review and merge bar

Reviews are done by the bot itself, never by a cloud agent. The bot checks out the exact head, runs the tests with and without the purego tag, writes and runs edge cases, checks invariants, runs benchstat near hot paths, runs apidiff and checks Bugbot. Copilot code review is treated as off until the maintainer says it works: the bot never waits for a Copilot review, but checks any Copilot comments that do appear and treats real findings like Bugbot's. It reaches one of three verdicts: MEETS BAR, NEEDS FEEDBACK or NEEDS MAINTAINER. Contributor PRs get a short approval right before the merge. Our own PRs merge without an approval review, after an independent review when they qualify. Exempt own PRs skip that independent review, but the merge gate still checks for unresolved real Copilot findings (recorded false positives are ignored, and a missing Copilot review is never waited for). When several PRs need the maintainer's input, the bot asks one PR at a time, as a card with just enough context to decide. See `review_rule_block.txt`.

```mermaid
flowchart TD
    PR["Pull request"] --> O{"Who opened it?"}
    O -->|"contributor"| CR["I review it myself on the exact head:<br/>checkout, tests with and without purego,<br/>edge cases, invariants, benchstat, apidiff, Bugbot,<br/>any Copilot comments (never wait for Copilot)"]
    CR -->|"pre-existing crash, over-read or OOM on main,<br/>and this PR is not itself that fix"| PF["Fix it in a public PR right away,<br/>neutral description"]
    PF --> V
    O -->|"our own PR (agent or chat)"| OR{"Qualifies for independent review?<br/>(behavior, state, encoding, writer)"}
    OR -->|"exempt: docs, CI, deps, Go upgrade"| G3
    OR -->|yes| IR["Independent review by me,<br/>not by the agent that wrote it<br/>(plus any Copilot comments)"]
    IR -->|"pre-existing crash, over-read or OOM on main,<br/>and this PR is not itself that fix"| PF2["Fix it in a public PR right away,<br/>neutral description"]
    PF2 --> G2
    IR --> G2{"Verdict MEETS BAR<br/>on that exact head?"}
    CR --> V{"Verdict"}
    V -->|"NEEDS FEEDBACK"| FB["Specific feedback to the contributor"]
    V -->|"NEEDS MAINTAINER"| E["Escalate to the maintainer"]
    V -->|"MEETS BAR"| G1{"All checks green, mergeable, no hold?<br/>(Bugbot not required for contributor fork PRs)"}
    G2 -->|no| FX["Send findings to the author agent,<br/>re-review the new head"]
    G2 -->|yes| G3{"All checks green incl. Bugbot,<br/>mergeable, no hold, no breaking change,<br/>no unresolved real Copilot finding<br/>(ignore recorded false positives;<br/>never wait if no Copilot review)?"}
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

### One run per PR, escalation holds, type and value changes (the maintainer's rule, Dec 10 2026)

- **One run per PR.** Before reviewing, posting, labeling, updating or merging anything on a PR, a run takes that PR's lock with `prlock.sh acquire`. If the lock is held by another run, the run does nothing on that PR. The lock is released by the run that holds it (release checks the owner label), and locks older than 3 hours are taken over atomically. The script fails closed: if anything goes wrong it reports LOCKED.
- **An escalation is a hold.** When a run escalates a PR to the maintainer, it sets that PR's "hold" in state.json to "awaiting the maintainer: <question> (<date>)". No run merges, approves or posts on a held PR until the maintainer answers in the parent chat, which clears the hold. Right before any approval or merge, the run re-checks state.json and the PR's live comments for a new hold or a different verdict on the same head.
- **Settle technical questions, and fix clear bugs.** Resolve open technical questions from the spec, the codebase and the tests, and come back with a definitive answer and the action to take, instead of asking the maintainer to answer something that can be figured out. When a bug is clear, fix it instead of asking, including a bug that plainly violates a method's own documented contract and the behavior of its sibling implementations. Crash, panic, over-read or OOM fixes that leave existing valid inputs' working results unchanged don't need the maintainer's approval. Any other change that makes existing valid inputs return different Go types or values still goes to the maintainer, except when the change restores a plainly violated documented contract.
- **No panic/recover as control flow.** A PR that uses panic and recover as control flow doesn't meet the bar; the bot asks for a different solution, such as an explicit state check.
- **Avoid brittle concrete type assertions.** Don't identify a type by asserting an unexported concrete type such as `c.Type().(*nullType)`. Prefer a structural invariant or an interface method such as `LogicalType()`, and ask for that in review when a PR spreads the concrete assertion.
- **Type and value changes go to the maintainer.** A change that makes existing valid inputs come back with different Go types or values needs the maintainer's call, even when it looks like a bug fix. Exceptions: a change that restores a plainly violated documented contract, and a crash, panic, over-read or OOM fix that leaves existing valid inputs' working results unchanged. Any other such change still goes to the maintainer. A PR that bundles several behavior changes gets feedback asking the contributor to split them into separate PRs, so each one can be discussed on its own.

### Security fixes (the maintainer's rules, Nov 27 and Dec 5 2026)

- **Public fixing always.** A bug that crashes, over-reads or runs out of memory, whether found in a review, by fuzzing or in a private report, is fixed in a public PR right away, without asking the maintainer first. A separate public fix is only for a bug already on main: not when the pull request under review is itself that fix, and not when the crash, over-read or OOM exists only in the pull request and is handled by the normal review verdict. The PR description and commits read like any other bug fix: they never mention advisories, advisory or CVE ids, reporters, or that a report exists. Publishing an advisory, credit and a CVE stay the maintainer's call.
- **Private security submissions.** PRs in a security advisory's temporary private fork are looked up in that private fork, reviewed, commented on or approved, and merged there like public PRs, to the same bar: hold check, review verdict and green checks. They are not merged, followed up or recreated publicly, and reviewing one does not open a public fix of that same issue. A different pre-existing crash, over-read or OOM on main found during that review still gets a neutral public fix. Everything about the private-fork PR stays private until the advisory is published.

## Cloud agent lifecycle

Cloud agents only do work that changes code. At most one runs at a time, shared by all routines, and work that finds no free slot is queued in the agent budget file. Agents never post on GitHub: they return proposed comments and a verdict, and the bot posts and merges. Agents are launched without naming a model, so they use the maintainer's default (Auto). After each run, including a run that stops before opening a PR, the bot checks which model actually ran and tells the maintainer if it wasn't Auto. See `agent_rules.txt`.

```mermaid
flowchart TD
    N["Routine or chat needs code work:<br/>fix, follow-up PR, conflicts, upgrade, release"] --> B{"Budget: is a cloud agent<br/>already running?"}
    B -->|yes| Q[("Append to queue in agent_budget.json,<br/>skip duplicates")]
    Q --> B
    B -->|no| L["Launch without naming a model (default: Auto),<br/>or reply to existing agent (a reply counts as a launch)"]
    L --> LG[("Log launch in agent_budget.json")]
    LG --> W["Agent works on a new branch from main,<br/>tests, edge cases, benchmarks"]
    W --> API{"Fix needs new exported API?"}
    API -->|yes| ST["Stop and report instead of opening a PR"]
    API -->|no| PR["Open one PR, wait for CI and Bugbot"]
    PR --> RP["Final report: PR URL, results, INVARIANTS,<br/>PROPOSED GITHUB COMMENTS, VERDICT"]
    ST --> MD{"Model that ran was Auto?"}
    RP --> MD
    MD -->|no| MT["Tell the maintainer which model ran"]
    MD -->|yes| DN{"Did the run open a PR?"}
    MT --> DN
    DN -->|no| DONE["Done: no PR to review"]
    DN -->|yes| RV
    RV["The bot reviews the PR itself.<br/>Cloud agents never review"]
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
