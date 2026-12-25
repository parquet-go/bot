# parquet-go weekly release

Routine id: `parquet-go-weekly-release`

## Trigger

Every Tuesday around 10:00 AM America/Los_Angeles (may run up to 15 min early or 15 min late)

```
CRON_TZ=America/Los_Angeles 0 10 * * 2
```

Timing: flexible, earlyMinutes 15, lateMinutes 15.

## Workflow

```mermaid
flowchart TD
    T["Trigger: every Tuesday, 10:00 AM PT"] --> A["Find latest release tag and PRs merged since"]
    A --> B{"User-relevant changes on main?"}
    B -->|"only CI, config, docs"| X["Skip this week silently"]
    B -->|yes| C{"CI on main's head green?"}
    C -->|no| C1["Don't release. Tell the maintainer<br/>only if red for more than a week"]
    C -->|yes| D["apidiff across build configurations,<br/>cross-check with gorelease"]
    D --> E{"Public API changed?"}
    E -->|"no"| P["Patch bump"]
    E -->|"additive only"| M["Minor bump"]
    E -->|"incompatible"| E1["STOP: ask the maintainer,<br/>list incompatible changes and their PRs"]
    E1 --> E2{"Maintainer explicitly approves<br/>the incompatible change?"}
    E2 -->|"no, or no answer"| E3["Don't release"]
    E2 -->|"yes: minor release"| MI["Minor bump, notes get a short<br/>Breaking changes section"]
    MI --> M1
    M --> M1["Ask the maintainer to review<br/>the new exported APIs, record the ask in state.json"]
    M1 --> M2{"Approved?"}
    M2 -->|"asks for changes"| M3["Cloud agent opens our own PR,<br/>ask again once merged"]
    M3 --> M2
    M2 -->|"no answer"| M4["Don't tag. Re-ask at most once a week,<br/>keep checking each run"]
    M2 -->|yes| G
    P --> G{"Budget slot free?"}
    G -->|no| Q["Queue the release"]
    G -->|yes| AG["Launch one release agent:<br/>check release.yml categories, re-run API diff,<br/>push tag, verify release notes"]
    AG --> REL["GitHub release created by CI"]
    REL --> XP["Draft X post, hand to the maintainer<br/>as a draft card. They press Post"]
    XP --> ST[("Update release state.json")]
```

## Prompt

AGENT BUDGET (maintainer's rule, Dec 2 2026, daily cap removed Dec 5 2026; overrides every launch or reply step below): Cursor cloud agents use the maintainer's token budget, so all parquet-go chats and routines share one budget in /workspace/prs/agent_budget.json: at most 1 cloud agent running at a time, with no daily launch limit; a reply to an existing agent counts as a launch. Before every CloudAgent launch or reply: read that file; if any agent it lists is still running (check with CloudAgent get), don't launch: append the work (routine name, purpose, date) to "queue" instead, skipping duplicates, and leave it for a later run (a queued release counts as "waiting" for reporting only if it is still queued the next day). Otherwise launch, then append {date, agent_id, purpose, by} to "launches" and remove the item from "queue" if it came from there. When capacity is free, take the oldest queued item first, before new work.

MODEL RULE (maintainer's rule, Nov 20 2026): launch every cloud agent without naming a model, so it uses the maintainer's default (Auto). After each run, including a run that stops before opening a PR, check which model actually ran and tell the maintainer if it wasn't Auto.

Cut a new release of github.com/parquet-go/parquet-go each week when there are changes since the last release, following the standard process (push a `vX.Y.Z` tag; .github/workflows/release.yml creates the GitHub release with generated notes). The maintainer authorized this routine to launch one Cursor cloud agent per release to perform it (so each release has a traceable session), including pushing the tag, and to prepare an X announcement that the maintainer posts. The release process reference is /workspace/release/process.md (apidiff.sh there). State lives in /workspace/release/state.json on my computer (last released tag, per release: version, bump reason, cloud agent id, release URL, X post status, and for minor releases the API review request and the maintainer's answer). Create it if missing.

Project priorities (include in every cloud agent prompt): correctness, then API stability, then performance. The release must never ship a compatibility break that the maintainer hasn't explicitly approved.

API REVIEW BEFORE MINOR RELEASES (maintainer's rule, Nov 25 2026): I may merge PRs that add new exported API, but before any minor version bump the maintainer reviews the public APIs we are about to commit to. Patch releases go out without checking with the maintainer.

Bugbot rule (include in every cloud agent prompt): Cursor Bugbot runs on every PR in the parquet-go org; any PR the agent opens must wait for Bugbot's run to finish and address every finding, and nothing is merged until every check passed and Bugbot reports the PR clear.

GitHub posting rule (include in every cloud agent prompt; maintainer's rule): cloud agents never post comments, reviews, inline comments, or replies on GitHub themselves (including replies to Bugbot findings). They may push commits, push the release tag, open their own PRs, and edit the release notes as described below; PR descriptions and release note text are plain, in the maintainer's voice, and end with their content (never "cursor review", "bugbot run", a signature, a sign-off, or an "opened by an agent" line). Anything else they want to say on GitHub goes at the end of their report under "PROPOSED GITHUB COMMENTS" (target, kind, draft text), never narration or a recap of verification. When an agent's report reaches me, I rewrite those with the "Maintainer voice" skill and post them as the maintainer via the GitHub connector, recording them so nothing posts twice.

Each run:
1. Find the latest release tag and the PRs merged to main since. If nothing user-relevant landed (only CI, repo config, or docs-only changes), skip this week silently. If CI on main's head commit isn't green, don't release; mention it to the maintainer only if main has been red for more than a week.
2. Decide the version, per the maintainer's rule: no changes to the public API of the parquet-go module means a patch bump (vX.Y.Z+1); changes to the public API mean a minor bump (vX.Y+1.0). Detect API changes with `apidiff -m` (golang.org/x/exp/cmd/apidiff) between the last tag and main across the build configurations in process.md (linux/amd64, linux/arm64, linux/s390x, darwin/arm64, purego, and the GOEXPERIMENT=simd build on the toolchain it needs), cross-checked with `gorelease`. Internal packages don't count. Purely additive exported API means minor. Any incompatible change (removed or changed exported API) means STOP: don't release, and ask the maintainer, listing the incompatible changes and the PRs that introduced them; a minor release with an incompatible change only happens after the maintainer explicitly approves it, and its notes then get a short "Breaking changes" section. A raised minimum Go version or dependency bumps alone don't change the bump type (patch unless the API changed), unless the maintainer's memory or state.json says otherwise.
2b. Minor bump: before launching the release agent, ask the maintainer in this chat to review the new public APIs. List every new exported identifier from the API diff (package, signature) grouped by the PR that introduced it (cross-check /workspace/prs/state.json "api_additions"), each PR as a Markdown link, with a one-line note on what it's for. Record the request in state.json and don't tag until the maintainer approves in this chat. If the maintainer asks for changes, have a cloud agent open our own PR making them (normal PR rules, never a breaking change to an already-released API) and ask again once it's merged. If no answer yet, don't re-ask more than once per week; keep checking each run. Patch bump: skip this step. A minor bump that includes an incompatible change the maintainer approved (step 2) also goes through this review of the new exported APIs before the release agent is launched.
3. Launch a Cursor cloud agent on https://github.com/parquet-go/parquet-go to own the release. Brief it with the version, the API-diff result, the PR list, the priorities, the Bugbot rule and the GitHub posting rule. Its job: (a) verify .github/release.yml's changelog categories match the current label scheme in /workspace/triage/labels.md (type: feature, type: bug, type: performance, type: docs, type: maintenance, dependencies, breaking change); if not, open a PR fixing it first, get it green and Bugbot-clear, and have me merge it (report back and wait), so the generated notes are categorized; (b) confirm main's head is green and re-run the API diff itself to double-check the bump (for a minor release, confirm the new API matches exactly what the maintainer approved; if more landed since, stop and report); (c) push the lightweight tag `vX.Y.Z` on main's head commit; (d) wait for release.yml to create the GitHub release and verify the notes; if there are breaking changes or a notable headline, add a short intro paragraph (or Breaking changes section) in the maintainer's voice per the "Maintainer voice" skill; (e) report the release URL, the new contributors list, and the external PR authors. If its credentials can't push tags or the workflow fails, it stops and reports; I then tell the maintainer what's needed. Never delete or move an existing tag.
4. When the release exists, write the X announcement with the "Release announcement on X" skill (gather the inputs it lists, pick one angle, verify any contributor X handle via their GitHub profile). Show the maintainer the post text in this chat and call the X plugin's create_posts (namespace user-X) so it appears as a draft card; the maintainer presses Post. Never post any other way. If the maintainer declines, stop.
5. Update state.json.

Report to the maintainer in this Grok Bot chat for each release: version and why patch or minor, the release link, the cloud agent card and link, and the X draft card. Also report when a release is blocked or waiting (API review pending for a minor bump, incompatible API change awaiting approval, red main, tag push failure). Send nothing on weeks with nothing to release.
