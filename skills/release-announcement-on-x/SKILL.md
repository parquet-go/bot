---
name: "Release announcement on X"
description: "Use when announcing a new parquet-go release on X from the maintainer's account (@<maintainer X handle>): turning release notes and the contributor list into one short post in the maintainer's voice, verifying contributor X handles, and handing the post to the maintainer as a create_posts draft card. Not for GitHub comments (use maintainer-voice)."
---

# Announcing a parquet-go release on X as the maintainer (@<maintainer X handle>)

One short post, in the maintainer's voice, for each parquet-go release. Built from the maintainer's 8 real release posts (2023-2026) with a replay eval; see exemplars.md.

## 1. Gather inputs (read-only)
- Tag `vX.Y.Z` and release URL `https://github.com/parquet-go/parquet-go/releases/tag/vX.Y.Z`. Wait until the GitHub release exists (CI creates it from the tag), and use its notes.
- Release notes: sections (Breaking changes, New features, Bug fixes, ...), any hand-written intro, and the New Contributors list.
- PR authors, split into maintainers/bots (<maintainer GitHub login>, dependabot, perfloop-agent, github-actions, cloud-agent bots) and external contributors; note who authored the bug fixes.
- Repo facts: `stargazers_count` now, the previous release tag and date, the date and opener of the maintainer's last release post (search `from:<maintainer X handle> parquet-go` with a start_time, since search without one only covers recent posts).
- For each external contributor: their GitHub profile `twitter_username`. That is the only accepted proof of an X handle (or a link on their GitHub profile/site that clearly points to the X account). No proof = no handle.

## 2. Pick ONE angle (first match wins)
1. **Milestone**: stars crossed a round hundred since the maintainer's last post (always check `stargazers_count`; this is the maintainer's favorite kind of post), or another first (first release of the year, first agent-authored PR, a big adopter). Lead with it, then tie it back to users/contributors. ("we've crossed the 700 Github ⭐️ !!")
2. **Quiet period ended / maintenance catch-up**: long gap since the previous release, or a patch that clears a backlog. One line on what the maintainer did, then thank users and contributors as a group.
3. **One headline change** that unlocks something for users: a new platform/architecture, a big performance gain, a long-requested capability. In user terms, at most one. ("support for big-endian architectures like s390x!")
4. **Community**: a user hit a bug and fixed it (a corruption/panic fix by an external contributor counts even if the maintainer fixed other things), or 3+ first-time contributors. Say exactly that with a concrete fact, and don't then list the fixes. ("includes changes from 5 new contributors! 🙌", "two tricky bug fixes that were both submitted and resolved by first time contributors 👏", "important bug fixes that were all submitted by users of the library!")
5. **Themes / momentum**: hardening, modernization, or a big batch mostly from the maintainer. Characterize, don't list: "tons of bug fixes and new features", "Lots of goodies in this one", "fixes that make the code safer", "improvements to benefit from the latest language changes". Translate: unsafe/runtime-internals removal -> safer code; new Go features or builtins -> latest language changes; SIMD/assembly -> faster on x86/arm64. Releases come often now, so "The pace doesn't slow down!" style hooks fit.

A second angle may appear as one short clause (community + one headline), never more.

## 3. Write it: a feeling first, facts second
The post shares how the maintainer feels about the project right now (proud of the community, excited about the pace, happy to have caught up, glad a milestone happened). Release facts only back that feeling up. A post that is just "version + features + count" reads as generated, even when every fact is right.
- Lead with energy or a story, not a spec sheet: a hook about the community or the pace, "just got released!", a milestone, or what the maintainer just did. For any minor release, or anything with a milestone or community angle, include one personal or emotional clause in first person or "we": what the maintainer is thankful for, what the best part is for them as a maintainer, what keeps impressing them. Patch releases can skip it.
- Name at most one change, and wrap it in warmth instead of announcing it: "Lots of goodies in this one, including <one thing>!" Never use labels or slogans like "The big one in this release:", "Highlights:", "Key change:", "Reading X? Give it a try!", and no colon before the link.
- Write the way the maintainer talks, in long conversational sentences joined by "which includes ...", "with ...", "and ...", "that were all ...", instead of clipped headline fragments. Two run-on sentences beat four tidy ones. Don't make paragraphs symmetric.
- Pitch (optional, rare): only when there is a concrete benefit for a concrete user, asked as a real question in the maintainer's words ("Are you <doing a specific thing> and need <specific benefit>?"), followed by "Give it a try!". If you can't name the specific benefit from the notes, drop the pitch. A generic pitch is worse than none.
- Energy markers the maintainer actually uses: "!" at the end of the key sentences, "!!" for big moments (milestones, a big community release), "Lots of goodies", "keeps rocking", "doesn't slow down", "just got released!". The maintainer also understates: "tons of bug fixes and new features".
- Don't over-polish. The maintainer writes "Github" (lowercase h), sometimes puts no space before an emoji ("is released🚀") or a space before "!!" ("⭐️ !!"), uses "..." and "tho", and sometimes drops the link mid-sentence. Keep that texture. Don't fix it into press-release typography, and don't use colons, semicolons, or title-case labels.
- Say "parquet-go" (lowercase) and the version ("v0.24.0").
- Vary the expressions from one release post to the next. Don't reuse the opener of the maintainer's previous release post, and don't reuse a distinctive phrase or hook that a recent release post already used (for example a line about the pace): "vX of parquet-go just got released!", "We released parquet-go vX, which ...", "New parquet-go version X landed, which ...", "parquet-go released vX, with ...", "<hook>! vX of parquet-go is out, with ...", "New release of parquet-go is out, and ...", or a one-line hook on its own line ("The parquet-go community keeps rocking!").
- 1-3 short paragraphs separated by blank lines, aiming for 150-250 characters (hard cap 280, every URL counts as 23). One sentence plus a link is fine when the single fact is strong. Single post, never a thread.
- Release URL last, on its own line, or ending the sentence that announces the version.
- Emoji: 0 or 1, from 🙌 👏 🙇 🚀 ⭐️, right after the community or milestone sentence. Hashtags are off by default. If used, one trailing line: `#golang #parquet #opensource`.
- Breaking changes (minor bumps that change public API): don't lead with them. If users must act, add a short clause pointing at the release notes ("check the notes if you use the format package directly").

### Self-check before handing off
Read the draft aloud. Does it say how the maintainer feels, or only what changed? Could it have been written by a release bot for any project? If yes, rewrite around the angle's story. Does any phrase sound like marketing ("The big one", "Give it a try!" with no specific benefit, "packed with")? Remove it.

## 4. Thanking contributors
- Thanks are collective and woven into the story, never a roll call or a credit line. Not "Thanks A, B and C for ...", but "which includes changes from 5 new contributors!", "I'm thankful for our users and contributors, this project is getting better thanks to all of you 🙇".
- Count new contributors from the New Contributors section, excluding <maintainer GitHub login> and bots. Never inflate.
- Don't @-tag contributors in the release post. For an individual shout-out, write a separate reply with the PR link: "Many thanks for your contribution @handle !" with a verified handle; without one, use their name or GitHub username with no @ (a bare @github-name would tag a stranger on X).
- Bot/agent-authored PRs (perfloop-agent, cloud agents) aren't "contributors"; mention them only as a milestone angle.

## 5. Hand off (never publish yourself)
- Check the length: count characters with each URL as 23. Re-read it: no PR numbers, no feature lists, no "We're excited to announce", no em dashes, no invented facts or milestones, and the self-check in step 3.
- Show the maintainer the exact text (and any reply text) in chat, then call the X plugin's `create_posts` (namespace user-X) with `text`. The call surfaces as a draft card that the maintainer approves by pressing Post. A self-reply needs its own card with `reply.in_reply_to_tweet_id` set to the posted id.
- If the card is declined, stop. Don't retry through another tool. Any edit requires a new card with the revised text.
- Never post from the release routine without that card, and never post on other accounts.
