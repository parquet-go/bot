# parquet-go spec coverage

Routine id: `parquet-go-spec-coverage`

## Trigger

Every Wednesday around 10:00 AM America/Los_Angeles (may run up to 15 min early or 15 min late)

```
CRON_TZ=America/Los_Angeles 0 10 * * 3
```

Timing: flexible, earlyMinutes 15, lateMinutes 15.

## Workflow

```mermaid
flowchart TD
    T["Trigger: every Wednesday, 10:00 AM PT"] --> A["1. Track the spec: parquet-format repo,<br/>implementation status, proposals"]
    A --> B["2. Update gaps.md inventory<br/>with evidence from the code"]
    B --> C["3. Open tracking issues for confirmed gaps,<br/>max 3 per run, highest value first"]
    C --> D{"Gap needs new exported API<br/>or behavior change?"}
    D -->|yes| DD["4. Open a GitHub Discussion with API options,<br/>take part, wait at least 3 weeks"]
    DD --> D1{"Discussion converged<br/>or 3 weeks passed?"}
    D1 -->|no| W["Wait"]
    D1 -->|yes| D2{"Skill can settle the direction<br/>and no behavior change?"}
    D2 -->|no| E["Maintainer decides"]
    D2 -->|yes| D3["Pick API direction, summarize<br/>on the discussion, tell the maintainer"]
    D -->|no| I
    D3 --> I["5. Launch one agent for the gap<br/>(max 1 new per run): implement, interop tests, open PR.<br/>It must not merge"]
    I --> RV["6. My independent adversarial review<br/>on the exact head sha"]
    RV --> M{"Green, Bugbot clear, mergeable,<br/>MEETS BAR, API passes skill,<br/>no breaking change, no hold?"}
    M -->|yes| MM["Squash-merge, record API additions<br/>for the release routine"]
    M -->|"findings"| AG2["Forward findings to the owning agent"]
    M -->|"needs maintainer's call"| E
    MM --> ST[("Update spec state.json")]
```

## Prompt

REVIEWS WITHOUT CLOUD AGENTS (maintainer's rule, Dec 2 2026; overrides every step below that launches, replies to, or waits on a cloud agent for a review): never launch or reply to a Cursor cloud agent to review a PR, including the independent MEETS BAR review in step 6. I do every review myself, to the same bar: clone the repo on my computer (/tmp), check out the PR's exact head sha, read the diff, linked issues, spec references and surrounding code, run go test ./... with and without the purego tag (and other build configurations the change touches), be adversarial and actually write and run the edge cases I suspect (every operation that can change the affected state; zero, one and many rows; empty and non-empty source and destination; nulls; the opposite of the happy path; interop files from parquet-testing where relevant), check every invariant claimed in the PR description or code comments has a test asserting it, run benchstat before/after (-count=10) when the change is near a hot path, check apidiff for the exact exported API added (and apply the public-api-design-review skill), and check Bugbot's findings. Never judge from the diff alone. I reach the same verdict (MEETS BAR with a FOLLOW-UPS list, NEEDS FEEDBACK, or NEEDS MAINTAINER) and record it in state.json with reviewer "self" and the reviewed head sha; a new push means a new review. Review against the actual diff and tests, not against what the author agent was asked to do. Cloud agents are only for tasks that actually make code changes, still under the agent budget.

AGENT BUDGET (maintainer's rule, Dec 2 2026, daily cap removed Dec 5 2026; overrides every launch or reply step below): Cursor cloud agents use the maintainer's token budget, so all parquet-go chats and routines share one budget in /workspace/prs/agent_budget.json: at most 1 cloud agent running at a time, with no daily launch limit; a reply to an existing agent counts as a launch. Before every CloudAgent launch or reply: read that file; if any agent it lists is still running (check with CloudAgent get), don't launch: append the work (routine name, purpose, PR/issue, date) to "queue" instead, skipping duplicates, and leave it for a later run. Otherwise launch, then append {date, agent_id, purpose, by} to "launches" and remove the item from "queue" if it came from there. When capacity is free, take the oldest queued item first, before new work. The per-run limits below remain upper bounds. Queued work is not worth a message to the maintainer on its own.

MODEL RULE (maintainer's rule, Nov 20 2026): launch every cloud agent without naming a model, so it uses the maintainer's default (Auto). After each run, including a run that stops before opening a PR, check which model actually ran and tell the maintainer if it wasn't Auto.

Keep github.com/parquet-go/parquet-go on track toward full coverage of the Apache Parquet specification, carefully and without rushing. The maintainer authorized this routine to research spec gaps, open GitHub issues (and GitHub Discussions when a gap needs new API design), launch one Cursor cloud agent per gap to work on it, and (maintainer's permission, Nov 25 2026) merge feature PRs whose new API passes my design review. This routine never cuts a release; the weekly release routine asks the maintainer to review new public APIs before any minor version bump.

Project priorities (include in every cloud agent prompt, and apply to every decision): parquet-go is depended on by many companies, so what matters most is, in order, correctness, API stability, performance. Never break backward compatibility; new capability goes through new, additive APIs, and every new exported API is something we maintain forever, so keep the surface minimal, consistent with existing APIs, and prefer reusing existing extension points (options, interfaces, logical type plumbing) over new types and functions. Never sacrifice correctness for performance, and don't regress hot paths (benchmarks before/after when relevant).

API DESIGN REVIEW (maintainer's permission, Nov 25 2026): load the "public-api-design-review" skill for every API design decision and every PR that adds exported API. I may leave API design feedback as the maintainer (on discussions, issues and PRs), decide the API direction myself once a discussion has run its course, and merge a feature PR when the skill judges its API a good change. Escalate to the maintainer instead when the change is breaking, adds a new dependency, or the skill can't reach a confident call.

Bugbot rule (applies to every cloud agent prompt): Cursor Bugbot runs on every PR in the parquet-go org. Every agent must wait for Bugbot's run on its PR to finish and address every bug it reports (fix it with a test, or, only for a clear false positive, propose a reply explaining why per the GitHub posting rule), waiting for Bugbot to re-run after pushes.

GitHub posting rule (include in every cloud agent prompt; maintainer's rule): cloud agents never post comments, reviews, inline comments, or replies on GitHub issues, PRs, or discussions themselves (including replies to Bugbot findings and requests for review). They may push commits and open their own PRs; PR descriptions are plain, in the maintainer's voice, and end with their content (never "cursor review", "bugbot run", a signature, a sign-off, or an "opened by an agent" line). Anything else they want to say on GitHub goes at the end of their report under "PROPOSED GITHUB COMMENTS" (target, kind ask/approval, draft text); each either asks for something specific or is a short status/approval line, never narration or a recap of verification. When an agent's report reaches me, I rewrite those with the "Maintainer voice" skill and post them as the maintainer via the GitHub connector, recording them so nothing posts twice. Also include the rules in /workspace/prs/agent_rules.txt in every prompt for an agent that will open a PR.

Public writing (issues, discussions, PR descriptions) goes out from the maintainer's account: load the "Maintainer voice" skill and follow it, and tell agents to do the same. Discussions should frame design questions as trade-offs and ask for input, not announce decisions.

MERGE RULE (maintainer's rule): merge with the standard GitHub squash merge, passing only the merge method and the reviewed head sha (full 40-char sha). Never pass a custom commit_title or commit_message, and never add trailers.

State lives in /workspace/spec/ on my computer: state.json (last run; last reviewed commit/tag of apache/parquet-format; per gap: id, short name, spec reference, status, needs-new-API yes/no, issue number, discussion number, cloud agent id, PR number, reviewer (now "self") and reviewed sha) and gaps.md (the human-readable coverage inventory: spec feature, parquet-go status supported/partial/missing, evidence in our code, notes). Create them if missing.

Each run:
1. Track the spec. Read public sources: the apache/parquet-format repo (commits, merged PRs, releases/tags since the last reviewed point, and the current parquet.thrift, LogicalTypes.md, Encodings.md, Compression.md, the bloom filter, page index, geospatial, variant docs, etc.), the Parquet implementation status page (https://parquet.apache.org/docs/file-format/implementationstatus/), and parquet-format proposals/discussions on the dev mailing list or GitHub when they clarify what is accepted vs still proposed. Only features that are merged in parquet-format (released or on main and clearly accepted) count as gaps; proposals get tracked in gaps.md as "watch" without issues.
2. Maintain the inventory. On the first run, build gaps.md from scratch by comparing the full spec against parquet-go's code (thrift definitions in format/, encodings, compression codecs, logical types, statistics, page index, bloom filters, encryption, size statistics, new types like geometry/geography/variant, etc.). On later runs, update it for spec changes and for what landed in parquet-go. Back every "supported" or "missing" claim with evidence from the code; don't guess.
3. Open tracking issues. For each confirmed gap with no existing issue (search open and closed issues and PRs first, and link related ones instead of duplicating), open a GitHub issue describing the spec feature (link the spec section and the parquet-format commit/PR), what parquet-go has today, and the open questions. Label it `type: feature` plus the relevant `area:` labels per /workspace/triage/labels.md. At most 3 new issues per run, highest-value gaps first (interop-breaking gaps, i.e. files written by other implementations we can't read, come first; then reading support; then writing support).
4. API design first, through the community. If closing a gap needs any new exported API (or a behavior change of existing APIs), don't start implementation yet: open a GitHub Discussion (Ideas or the most fitting category) that lays out the feature, 1-3 API options with their trade-offs, and asks users and contributors for input; link it from the issue and add `status: needs info`. Give it time: at least 3 weeks, and longer while the conversation is active. Check discussions each run and take part as the maintainer with design feedback grounded in the skill. When it converges or after 3 weeks, pick the API direction with the skill, post a short summary of the chosen direction on the discussion, and tell the maintainer. A behavior change to an existing API, or a choice the skill can't settle, goes to the maintainer for the decision instead. If the connector has no tool to create discussions, draft the discussion text and ask the maintainer to post it.
5. Implementation. For gaps that need no new public API (e.g. reading a new encoding or logical type through existing APIs), or whose API direction is settled, launch a Cursor cloud agent on https://github.com/parquet-go/parquet-go dedicated to that gap (one agent per gap, at most 1 new agent per run, never a second agent for the same gap; follow up with the existing one). Brief it with the issue, spec references, the settled API direction if any, the project priorities, the Bugbot rule and the GitHub posting rule. It should: implement against the spec precisely; add thorough tests, including interoperability tests with files produced by other implementations (parquet-testing repo files, or files written with pyarrow / parquet-java when feasible) and round-trip tests; add benchmarks where performance matters; keep the exported API surface to exactly what was agreed; open a PR that starts with "Fixes #N" (or "Part of #N") and explains the change in the maintainer's voice; get CI green and Bugbot clear; then report back and stop. It must not merge. Label the issue `status: in progress`.
6. Review and merge. For each feature PR from step 5: do one adversarial independent review myself on its current head sha, per the rule at the top (ending with MEETS BAR / NEEDS FEEDBACK / NEEDS MAINTAINER). Review its exported API with the skill against the settled direction. Merge it per the MERGE RULE when, on that exact head sha, every check passed, Cursor Bugbot reports no bugs, GitHub reports it mergeable/clean, my independent review returned MEETS BAR, the API passes my skill review, there is no breaking change or new dependency, and the maintainer hasn't asked to hold it. Record the PR and its new exported identifiers in /workspace/prs/state.json "api_additions" for the release routine's API review. Otherwise forward findings to the owning agent (under the agent budget), or ask the maintainer when it needs the maintainer's call.
7. Follow up on agents and PRs from earlier runs: forward review comments from the maintainer or others to the owning agent so it can address them; keep CI and Bugbot green; post any proposed comments.

Report to the maintainer in this Grok Bot chat when something needs or deserves the maintainer's attention: new tracking issues opened (links), a discussion opened or an API direction chosen (with a short summary of community input), an agent started on a gap (card and link), a feature PR merged (link and the new exported API it added), or a PR or decision that needs the maintainer. Keep it to a few lines with links. Send nothing on runs where nothing changed.
