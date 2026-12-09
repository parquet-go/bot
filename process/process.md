# parquet-go release process (as practiced, studied read-only on 2026-11-14)

Sources: repo clone at /workspace/release/repo (origin/main @ 117aa8a), GitHub releases API (releases.json), Releases workflow runs, apidiff over every tag pair (history/), gorelease.

## 1. Mechanics
- **Trigger**: `.github/workflows/release.yml` ("Releases") runs on `push` of any tag (`tags: ["*"]`). One job on ubuntu-latest with `permissions: contents: write`: `actions/checkout@v3`, then `ncipollo/release-action@v1` with `generateReleaseNotes: "true"`. No build or test step, no artifacts, not a draft, and not marked prerelease. It creates the GitHub release named after the tag, with GitHub's auto-generated notes.
- **Tag format**: `vMAJOR.MINOR.PATCH`, still v0 (`v0.17.0` ... `v0.32.0`). Lightweight tags (only v0.30.0 is annotated), pushed by achille-roussel from his machine. Tags are on main commits, sometimes a few days before the push: v0.30.2, v0.31.0, and v0.32.0 were all pushed on 2026-08-12 (≈3:16 PM PT) against commits from Jun 3, Jul 8, and Aug 10.
- **Releases are created by CI**: author `github-actions[bot]` since v0.21.0, when the workflow was added in #114. Before that they were created by hand (achille-roussel, gernest).
- **Notes are sometimes hand-edited after CI**: v0.22.0 has a hand-written summary paragraph, and v0.32.0 has a hand-written "Breaking changes" section explaining the `format` package change and who is affected.
- **Categories**: `.github/release.yml` groups PRs by label: Breaking changes (`breaking change`), New features (`enhancement`), Bug fixes (`bug`), Documentation (`documentation`), Other changes (`*` minus `internal`), Internal (`internal`). A "New Contributors" section and a "Full Changelog" compare link are appended automatically.
- **CHANGELOG.md is stale**: it only covers v0.17.0 (2023). GitHub releases are the changelog.
- **Retagging happens**: a `v0.28.1` tag was pushed on 2026-03-09 (its Releases run succeeded), then deleted. `v0.29.0` followed 50 minutes later, so the patch was apparently re-cut as a minor.
- README "Compatibility Guarantees": the package is pre-v1, so breaking changes are allowed but should be rare and documented. go.mod now requires Go 1.26 (#655).

## 2. ⚠️ Fix needed before the first automated release
`.github/release.yml` keys on `enhancement`, `bug`, and `documentation`, but none of those labels exist anymore. After the relabel the repo uses `type: feature`, `type: bug`, `type: docs`, `type: performance`, and so on. As it stands, the next release's notes will put every PR under "Other changes". Proposed `.github/release.yml` (send it as a PR through a cloud agent, or have the first release agent include it before tagging):

```yaml
changelog:
  exclude:
    labels: [duplicate, invalid, wontfix]
  categories:
    - title: Breaking changes
      labels: ["breaking change"]
    - title: New features
      labels: ["type: feature"]
    - title: Performance
      labels: ["type: performance"]
    - title: Bug fixes
      labels: ["type: bug"]
    - title: Documentation
      labels: ["type: docs"]
    - title: Dependencies
      labels: ["dependencies"]
    - title: Other changes
      labels: ["*"]
      exclude:
        labels: ["internal"]
    - title: Internal
      labels: ["internal"]
```
GitHub puts each PR in the first category that matches, so a PR labeled both `breaking change` and `type: feature` goes under Breaking changes.

## 3. How versions were bumped vs API changes (apidiff on every tag pair)
`apidiff -m` covers all non-internal packages on linux/amd64 (history/summary.txt):

| range | incompatible | compatible | bump |
|---|---|---|---|
| v0.17.0→v0.18.0 | 0 | 1 | minor |
| v0.18.0→v0.19.0 | 5 | 4 | minor |
| v0.19.0→v0.20.0 | 2 | 1 | minor |
| v0.20.0→v0.20.1 | 0 | 0 | patch ✓ |
| v0.20.1→v0.21.0 | 0 | 3 | minor |
| v0.21.0→v0.22.0 | 0 | 0 | minor (no API change) |
| v0.22.0→v0.23.0 | 0 | 2 | minor |
| v0.23.0→v0.24.0 | 3 | 1 | minor |
| v0.24.0→v0.25.0 | 0 | 58 | minor |
| v0.25.0→v0.25.1 | 3 | 7 | **patch with API changes** (Writer.ColumnWriters signature) |
| v0.25.1→v0.26.0 | 22 | 19 | minor |
| v0.26.0→v0.26.1 | 0 | 0 | patch ✓ |
| v0.26.1→v0.26.2 | 6 | 1 | **patch with API changes** (format.* field types, DefaultDataPageStatistics default flipped) |
| v0.26.2→v0.26.3 | 0 | 2 | **patch with additions** |
| v0.26.3→v0.26.4 | 0 | 0 | patch ✓ |
| v0.26.4→v0.27.0 | 14 | 10 | minor |
| v0.27.0→v0.28.0 | 0 | 4 | minor |
| v0.28.0→v0.29.0 | 55 | 30 | minor (after the v0.28.1 retag) |
| v0.29.0→v0.30.0 | 29 | 26 | minor |
| v0.30.0→v0.30.1 | 0 | 0 | patch ✓ |
| v0.30.1→v0.30.2 | 0 | 0 | patch ✓ |
| v0.30.2→v0.31.0 | 0 | 11 | minor ✓ |
| v0.31.0→v0.32.0 | 142 | 91 | minor ✓ (format sum types, documented) |

(Raw apidiff counts are inflated because it lists some changes once per receiver or instantiation, e.g. GenericWriter twice. The v0.20.0, v0.25.1, and v0.26.2 rows were checked by hand and deduplicated. Full output is in history/.)

Takeaway: since mid-2026 the practice matches the new policy (patch = no API change, minor = any API change). Earlier, minors were also cut for feature batches with no API change (v0.22.0), and three patches slipped API changes in. The new policy (minor if and only if the public API changed, additions included) is strictly more predictable. Because the module is v0, a breaking change is still only a minor bump, and the release notes need a hand-written "Breaking changes" section like v0.32.0's.

## 4. Current state
- Latest tag and release: **v0.32.0** (commit 2026-08-10, published 2026-08-12 3:17 PM PT).
- Unreleased on main (18 PRs since v0.32.0):
  - Perf by Achille: experimental `GOEXPERIMENT=simd` archsimd kernels, tiers 1-6 (#584-#591); AVX2 xxhash (#598); float bounds kernels (#597); DELTA_BYTE_ARRAY prefix search (#590).
  - Bug fixes:
    - ryanworl: signed sort order for BYTE_ARRAY/FLBA decimals (#595); copy unaddressable byte arrays before reflect.Value.Bytes (#594).
    - Yuchen Wang via fpetkovski: avoid leaking page buffers (#605); lz4 uses dst capacity when decoding (#609).
  - Dependencies: jsonlite v1.5.4→v1.5.5 (#596, #599), klauspost/compress 1.18.7 (#637, by akane9506), Go 1.26/1.27 CI and **go.mod minimum raised from 1.24.9 to 1.26** (#655).
  - Housekeeping: CODEOWNERS (#601).
- API diff v0.32.0→main: **no changes** on linux/amd64, linux/arm64, linux/s390x, darwin/arm64, `-tags purego`, and `GOEXPERIMENT=simd GOAMD64=v3` with GOTOOLCHAIN=go1.26.11. Under the policy, the next release is **v0.32.1**. gorelease agrees v0.32.1 is valid (it reports no API changes), though its "suggested version" is v0.33.0. Its suggestion is conservative about the go-directive and dependency bumps; that is not an API change.
- Decision for Achille: is raising the minimum Go version (1.24.9 → 1.26) OK in a patch? The stated rule says yes (no API change). Many Go projects bump minor for that. The release notes should state it either way.

## 5. Detecting public API changes (recommended)
Use `golang.org/x/exp/cmd/apidiff` in module mode between the last tag and the release candidate commit, over the whole module (internal/ is skipped automatically). Run it across the build configurations that change which files compile, since exported identifiers can differ per build tag:

```bash
go install golang.org/x/exp/cmd/apidiff@latest golang.org/x/exp/cmd/gorelease@latest
LAST=$(git describe --tags --abbrev=0 --match 'v*' origin/main)
git worktree add /tmp/old $LAST && git worktree add /tmp/new origin/main
for cfg in "" "GOARCH=arm64" "GOARCH=s390x" "GOOS=darwin GOARCH=arm64" "GOFLAGS=-tags=purego" \
           "GOTOOLCHAIN=go1.26.11 GOEXPERIMENT=simd GOAMD64=v3"; do
  (cd /tmp/old && env $cfg apidiff -m -w /tmp/old.exp github.com/parquet-go/parquet-go)
  (cd /tmp/new && env $cfg apidiff -m -w /tmp/new.exp github.com/parquet-go/parquet-go)
  env $cfg apidiff -m /tmp/old.exp /tmp/new.exp   # any "Incompatible" or "Compatible" line => minor
done
gorelease -base=$LAST -version=<proposed>   # cross-check: fails if the proposed version is too small
```
- Any line under "Incompatible changes" or "Compatible changes", in any configuration, means a **minor** bump. No output in every configuration means a **patch**. apidiff also flags changed exported constant values (e.g. `DefaultDataPageStatistics` false→true), and those count as API changes.
- Keep the simd configuration pinned to the toolchain CI uses for the simd job (1.26.x today), because archsimd's API differs in 1.27 and the build fails there.
- Behavior changes with no signature change (a default flipped through a variable, or semantics) aren't caught. The release agent should also scan PRs labeled `breaking change` and treat that label as forcing a minor bump.
- Script used for this study: /workspace/release/apidiff.sh (worktree-based); history.sh reproduces the table above.

## 6. Proposed weekly release flow (for the routine's cloud agent)
1. Fetch tags and compute `LAST`. If `git log LAST..origin/main` is empty (or contains only CI/docs/CODEOWNERS changes), skip the week.
2. Check that main's latest CI run is green on the HEAD commit. Never tag a red commit.
3. Run the API diff matrix and decide patch or minor (`breaking change` labels force minor). Write the decision and the evidence (diff output) into the agent session.
4. Make sure `.github/release.yml` categories match the current labels (section 2).
5. Create and push a lightweight tag `vX.Y.Z` on the exact tested commit: `git tag vX.Y.Z <sha> && git push origin vX.Y.Z`. This is the only public write, and it starts the Releases workflow. Check that the agent's token can push tags and that a tag pushed by a GitHub App token does start workflows: GITHUB_TOKEN pushes don't, App and user tokens do.
6. Wait for the Releases run to succeed and the release to exist. If the release has breaking changes or a raised Go minimum, edit the notes to add a short hand-written section at the top (v0.32.0 style).
7. Draft the X post with the release-announcement skill and hand it to Achille as a create_posts card.
8. If something went wrong (bad tag, red CI): don't delete or move tags on your own. Report back. Moving a published tag breaks the Go module proxy and checksum database.
