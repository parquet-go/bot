# bot

Configuration of the bot that helps maintain parquet-go: skills, routines and process docs.

## What the bot does

It helps me with the day to day of [parquet-go](https://github.com/parquet-go/parquet-go), and its sibling packages bitpack and jsonlite. It triages new issues and pull requests, reviews and merges pull requests, cuts releases, tracks parquet spec coverage, and keeps dependencies and supported Go versions up to date. The priorities are correctness first, then API stability, then performance. Anything that publishes something in my name, or that changes the public API, comes to me first.

## How it works

The routines watch GitHub, review pull requests, and merge the ones that meet the bar. The weekly release then decides patch or minor with apidiff. Separately, the bot keeps a private working memory. The weekly config sync routine (Fridays) promotes durable rules from that memory into the skills and routines here, through pull requests that I merge. It also applies merged pull requests to the live config, exports drift, and keeps the workflow diagrams in sync with the text.

```mermaid
flowchart TD
    subgraph EV["Routines"]
        direction TB
        T1["Issue triage<br/>(GitHub email)"]
        T2["PR shepherd<br/>(GitHub email)"]
        T3["Daily catch-up<br/>(8 AM and 4 PM)"]
        T4["Weekly issue sweep<br/>(Tuesday)"]
        T5["Spec coverage<br/>(Wednesday)"]
        T6["Code quality<br/>(Thursday)"]
        T7["Dependency upgrades<br/>(daily)"]
        T8["Go version upgrades<br/>(Monday)"]
        T9["Weekly release<br/>(Tuesday)"]
    end
    EV --> RV["Review<br/>(done by the bot,<br/>no cloud agents)"]
    RV --> MG{"Meets the bar?"}
    MG -->|yes| MR["Merge"]
    MG -->|"needs a decision"| MA["Maintainer decides"]
    MR --> REL["Release on GitHub"]

    subgraph SY["Config sync loop"]
        direction TB
        MEM[("Private working memory")]
        CS["Bot config sync<br/>(Friday)"]
        BOT[("parquet-go/bot:<br/>skills, routines, process")]
        LIVE["Live config:<br/>skills and routine prompts"]
        MEM -->|"lasting rules"| CS
        CS -->|"PR promoting rules"| BOT
        BOT -->|"maintainer merges,<br/>then applied to live"| LIVE
    end
    LIVE -.->|"routines drive the work"| EV
```

## Layout

- `skills/` holds the skills the bot loads when it writes in my voice, reviews public API changes, or drafts a release announcement.
- `routines/` holds one file per routine. A routine is a saved prompt that runs on a schedule, or when GitHub sends a notification email. Each file has the trigger, a Mermaid workflow diagram and the prompt as it is saved.
- `process/` holds the working documents the routines and the bot rely on: the rules given to cloud agents, the review rules, the label scheme, the release process, the API diff scripts, the per-PR lock script `prlock.sh` and `workflows.md` with diagrams of the shared processes.

## Memory stays out

The bot keeps a private working memory. It is not in this repository. Rules that should last live in the skills and routine prompts here, where they are versioned and reviewable. The weekly config sync routine reads the bot's memory, finds rules that are not encoded here yet, and opens a pull request that moves them into the right skill or routine. I review and merge those like any other change.
