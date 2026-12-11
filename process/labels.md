# parquet-go/parquet-go label scheme

Source of truth for the hourly triage routine. Labels were set up on 2026-11-14 (PT); renamed labels kept their history.

## Type (exactly one per item)

Exactly one `type:` label on every issue and PR, open or closed. Pick by the work itself, not the title prefix: a PR that only adds a regression test is `type: maintenance`; a fix for wrong behavior is `type: bug` even if titled "feat"; a support or how-to question with no code change is `type: question`.

| Label | Color | Description | Formerly |
|---|---|---|---|
| `type: bug` | #d73a4a | Something is broken: wrong results, crashes, corrupt files, or spec violations | `bug` |
| `type: feature` | #1d76db | New capability or API, or an extension of existing behavior | `enhancement` |
| `type: performance` | #0e8a16 | Speed, memory, or allocation improvements without behavior changes | `performance` |
| `type: docs` | #0075ca | README, godoc, examples, or other documentation | `documentation` |
| `type: question` | #d876e3 | Usage question or support request, no code change expected | `question` |
| `type: maintenance` | #5319e7 | CI, tests, refactors, tooling, dependency bumps, and releases |  |

## Area (1-3 when clear)

Add 1-3 `area:` labels when the area is clear; skip when genuinely none (governance, releases, security contact). Use the files a PR touches as the main signal.

| Label | Color | Description | Formerly |
|---|---|---|---|
| `area: schema` | #c5def5 | Schema construction, nodes, column paths, and schema conversion |  |
| `area: reader` | #c5def5 | Reading files: File, Reader, GenericReader, pages, and column chunks |  |
| `area: writer` | #c5def5 | Writing files: Writer, GenericWriter, page and row group output |  |
| `area: encoding` | #c5def5 | Encodings (plain, dictionary, RLE, delta, byte stream split) and bloom filters |  |
| `area: compression` | #c5def5 | Compression codecs: snappy, gzip, zstd, lz4, brotli |  |
| `area: logical types` | #c5def5 | Logical and converted types: decimal, time, timestamp, UUID, JSON, maps, lists |  |
| `area: row groups` | #c5def5 | Row groups, buffers, sorting, merging, and row/column conversion |  |
| `area: struct mapping` | #c5def5 | Mapping Go types to parquet: struct tags, reflection, deconstruct/reconstruct |  |
| `area: build` | #c5def5 | Go versions, CI workflows, platforms and architectures, assembly, purego |  |

## Status (open items only)

Only on OPEN items, at most one. Remove all `status:` labels when an item closes. `needs info`: we asked the reporter/author something and are waiting. `needs repro`: unconfirmed bug with no file, program, or test. `ready`: well understood, nobody working on it yet (candidate for a cloud agent). `in progress`: an open PR addresses it, or someone/a cloud agent owns it; open PRs default to `in progress` unless waiting on the author (`needs info`).

| Label | Color | Description | Formerly |
|---|---|---|---|
| `status: needs info` | #fbca04 | Waiting on the reporter to answer a question; open items only | `need more info` |
| `status: needs repro` | #f9d0c4 | Bug not confirmed yet; needs a reproducer (file, program, or test); open only |  |
| `status: ready` | #0e8a16 | Enough context to work on; open items only |  |
| `status: in progress` | #bfd4f2 | Someone, or a cloud agent, owns the fix; open items only |  |

## Resolution (closed items)

On closed items only. `stale` is applied by the triage routine when it auto-closes an item after 90 days with no reply to our question (always together with a short note that it can be reopened).

| Label | Color | Description | Formerly |
|---|---|---|---|
| `duplicate` | #cfd3d7 | Already tracked by another issue or pull request |  |
| `invalid` | #e4e669 | Not a valid report or change: user error, spam, or off-topic |  |
| `wontfix` | #ffffff | Acknowledged, but we decided not to change this |  |
| `stale` | #eeeeee | Closed after 90 days without a reply from the reporter; reopen any time |  |

## Flags

Optional, combine freely with type/area. `dependencies` goes on every Dependabot/dependency-bump PR together with `type: maintenance`.

| Label | Color | Description | Formerly |
|---|---|---|---|
| `breaking change` | #d91e37 | Changes or removes a public API or behavior users depend on |  |
| `internal` | #dfd19f | Changes internal packages or unexported APIs only; no user-visible impact |  |
| `dependencies` | #0366d6 | Updates a Go module or GitHub Actions dependency (Dependabot and manual bumps) |  |
| `good first issue` | #7057ff | Well scoped and approachable for first-time contributors |  |
| `help wanted` | #008672 | Maintainers would welcome a contribution for this |  |

## Area hints (file → area)

- `schema.go`, `node.go`, `column_path.go`, `convert.go` → schema
- `reader.go`, `file.go`, `column_chunk.go`, `page*.go`, `offset_index.go`, `column_index*.go`, `search.go` → reader
- `writer*.go` → writer
- `encoding/`, `dictionary*.go`, `bloom*`, `hashprobe/`, `format/` thrift → encoding
- `compress/` → compression
- `type_*.go`, `variant*`, `null*.go`, geometry/geography, decimal, time, UUID, JSON, LIST/MAP → logical types
- `buffer*.go`, `merge*.go`, `sorting*.go`, `row_group*.go`, `multi_row_group.go`, `column_buffer*.go` → row groups
- `column_buffer_reflect.go`, `column_buffer_write.go`, `tags.go`, `row.go`, `row_builder.go`, `value.go`, protobuf mapping → struct mapping
- `.github/`, `go.mod`, `Makefile`, `*.s`, `*_purego.go`, `*_amd64.go`, archsimd → build

## Routine rules

- Every new issue/PR gets a type, areas when clear, and (while open) one status.
- Never delete labels. Change label definitions only by editing this file and the repo together.
- When an item closes: drop its `status:` label; add `stale` only if the routine closed it for no reply after 90 days.
- `labels` in update_issue REPLACES the full set: always send the complete list.
