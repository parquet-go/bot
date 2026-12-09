# bot

Configuration of the bot that helps maintain parquet-go: skills, routines and process docs.

## What the bot does

It helps me with the day to day of [parquet-go](https://github.com/parquet-go/parquet-go), and its sibling packages bitpack and jsonlite. It triages new issues and pull requests, reviews and merges pull requests, cuts releases, tracks parquet spec coverage, and keeps dependencies and supported Go versions up to date. The priorities are correctness first, then API stability, then performance. Anything that publishes something in my name, or that changes the public API, comes to me first.

## Layout

- `skills/` holds the skills the bot loads when it writes in my voice, reviews public API changes, or drafts a release announcement.
- `routines/` holds one file per routine. A routine is a saved prompt that runs on a schedule, or when GitHub sends a notification email. Each file has the trigger and the prompt as it is saved.
- `process/` holds the working documents the routines and the bot rely on: the rules given to cloud agents, the review rules, the label scheme, the release process and the API diff scripts.

## Memory stays out

The bot keeps a private working memory. It is not in this repository. Rules that should last live in the skills and routine prompts here, where they are versioned and reviewable. A weekly routine reads the bot's memory, finds rules that are not encoded here yet, and opens a pull request that moves them into the right skill or routine. I review and merge those like any other change.
