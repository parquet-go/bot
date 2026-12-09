---
name: public-api-design-review
description: >-
  Use when reviewing, or deciding what to say about, a parquet-go (or
  bitpack/jsonlite) pull request, issue or design proposal that adds, renames,
  removes or changes exported API or exported behavior: new exported functions,
  types, methods, interfaces, options, struct tags, constants, error values,
  signature changes, panics vs errors, defaults, or config surface. Predicts
  what the maintainer would catch, ask and propose, and whether the maintainer would
  approve. Pair with maintainer-voice for wording.
---
# Public API design review, the way the maintainer does it

The maintainer (`<maintainer GitHub login>`) wrote parquet-go and reviews every new exported API as something the project maintains forever. Priorities in order: **correctness, API stability, performance**. This skill is about the *substance* of the review: what they look at, what they catch, what they propose instead, and when they simply approve. For tone and phrasing use `/home/box/agent-data/workflows/maintainer-voice/SKILL.md` (and its `exemplars.md`); do not restate the voice rules here.

## Step 0: build the exported-API delta before judging

1. List every exported identifier the PR adds, removes or changes (`+func [A-Z]`, `+type [A-Z]`, new fields on exported config structs, new struct tag keywords, changed signatures, new methods on exported interfaces, new error vars, new constants). Ignore unexported churn for the API verdict.
2. For each one, search the repo for **precedent**: how are siblings named and shaped? (`rg "^func [A-Z]\w*\(.*\) WriterOption" *.go`, `ls encoding/`, `rg "func \(.*\) File\(\)"`, the stdlib equivalent.) Most of the maintainer's API comments are "we already have X, let's match it".
3. Read the linked issue and earlier discussion: is there already a decision (a prior PR, an earlier comment by the maintainer, an issue thread) that this PR should follow? Pointing to it is often the whole review.

## The checklist (in the order the maintainer usually weighs it)

1. **Does it break anything?** Changing an exported signature, adding a method to an exported interface, changing a return type, changing a default, or changing behavior callers rely on.
   - Default answer: "I don't think we should break the API here, this method is likely to be depended on by client applications." Then offer 1-2 non-breaking alternatives in Go: a **new method** (`ColumnIndexTo(r *format.ColumnIndex)`), an **optional extension interface** checked with a type assertion (documented, often not even exported), a **variadic options** parameter, or composing existing calls (open with `OpenFile` first, then pass the `*File`, instead of making `NewGenericReader` return an error).
   - **Who can implement or call it outside the package?** That decides whether a "break" matters. Adding a method to an interface whose only implementations live in the same package (`thrift.Reader`) is fine: "I'm OK with this level of breaking change, all implementations of this interface should be in the `thrift` package." Changing an interface applications implement or a function they call (`ColumnIndex`, `NewGenericReader`) is not. Same for a method introduced a few weeks ago: "pre-v1.0, and this change was introduced very recently so unlikely to have any dependents".
   - Adding a variadic param to an existing function still breaks programs that use the function as a value; the maintainer says so.
   - The maintainer *accepts* a break when the benefit is clearly worth it and there's no clean alternative ("It's a bit unfortunate that we have to introduce this breaking change, but I agree that the benefits outweigh the cost 👍"), and then asks for upgrade documentation explaining why and how to adapt. "pre-1.0" is a reason the maintainer cites.
2. **Precedent and naming consistency** (repo first, then stdlib, then the Parquet spec).
   - Match sibling names: `EqualNodes` because `Equal(Value, Value)` exists; `SkipPageBounds` next to `SkipPageIndex`; `PagesFrom`/`ColumnIndexFrom` rather than `...WithReader` (an `io.ReaderAt` is not an `io.Reader`); `FileReadMode` next to other `File*` options; `File() FileView` on writers because readers already have it.
   - Options are never prefixed `With*`; option constructors are bare names (`SkipPageIndex`, `PrefetchBloomFilters`, `DefaultEncodingFor`).
   - Struct-tag keywords follow stdlib style: no underscores (`writezero`, like `omitempty`/`omitzero`), and the existing `name(arg)` syntax (`timestamp(millisecond)`, `decimal(p,s)`, so `id(n)` not `id=n`). Prefer words over booleans.
   - Booleans should default to `false`: name the option so the zero value is the default (`PrefetchBloomFilters`, not `LazyLoadBloomFilters = true`); avoid inverted names (`writePageBounds`, not `skipBounds`).
   - Suffix meaning in this repo: `Writer` means something that streams rows/bytes and returns errors; `Encoding` is the type in every `encoding/*` package and does both encode and decode; a `...Writer` interface whose methods don't return errors reads oddly (`ValueBuilder`). Names shouldn't claim a scope they don't have (`VariantWriterTarget` has nothing variant-specific).
   - Use Go-native types at the boundary: `int` rather than `int32` when the width is an implementation detail; `[16]byte` rather than a third-party `uuid.UUID`; `reflect.StructField` by value like the `reflect` package does.
   - Identifier consistency includes fields on existing types, even unexported ones: if neighboring fields are already named `config`, a new field is `config`, not `cfg`.
3. **Smallest surface; reuse what exists.**
   - "Any reasons we couldn't use `X` for this?" Existing wrappers (`Optional(Group{...})` instead of adding a field to `Group`), existing helpers (`MergeRowReaders`, `NewRowGroupRowReader`, `EqualNodes`), the `deprecated` package for legacy layouts, an existing logical type that already covers the case (8-bit ints map to INT32).
   - A thin exported wrapper around an unexported function is "an extra (and untested) function": the maintainer would rather export/rename the existing function (`schemaOf` -> `SchemaOfType`) than add a wrapper, and the maintainer picks the shorter expressive name.
   - Is the new export needed by applications at all? If not: unexport now, "it's easier to export later than take away and break programs." Don't export a sentinel/marker interface just so another package can detect a type; move the check into that package.
   - Can it be **documented instead of exported**? (an interface the `io.ReaderAt` may optionally implement, checked by type assertion, rather than a new exported interface plus a config field).
   - Keep the top-level `parquet` package lean: put domain types in their subpackage (`variant`, `format`, a `schema` package).
   - Maintenance cost counts more than line count: a large hand-written decoder or a method that must be kept in sync across `Writer`, `GenericWriter[T]` and `SortingWriter[T]` is expensive. Prefer one method returning a view (`File() FileView`) over N mirrored methods. "I would like to find a balance where we don't have to take on the maintenance of such a large code surface area."
4. **Generality: one model, not a one-off knob.**
   - Booleans for a single use case don't scale; generalize along an axis the library already has (default encoding *per kind* like default compression: `DefaultEncodingFor(kind, enc)` + `DefaultEncoding(enc)`).
   - Leave scaffolding for growth: options structs/variadic options instead of positional params; hold a `*SchemaConfig` rather than one field; per-tag options rather than a bag type.
   - Sometimes the maintainer floats an interface instead of an enum (`PageReadMode` as an interface the app can implement), explicitly unsure: "I'm not entirely convinced that it is a better model, but I wanted to bring it up for discussion."
5. **Hard to misuse.** Positional booleans and consecutive same-typed params (`SortFuncOf(t, d, r, false, false)`) are flagged; a variadic param where only the first element is used is flagged; prefer returning a concrete struct (`StructTag`) over `[3]string`; doc comments must say which side is "from" and "to".
6. **Panic vs error vs silent.**
   - Panics are for programmer misuse: invalid options, overriding a standard encoding in a registry, registering `NotSupported`, a schema with zero columns (OK because "we are already panicking, this will fail faster and with a more descriptive error"), a `nil` receiver/argument that the API never allows.
   - Data- or file-dependent conditions return errors. Silently doing nothing is the worst option ("Error or panic would probably be better than silently doing nothing").
   - Don't add `nil` checks for pointers that can't be nil; "panics for accessing nil pointers seem like a good enough safeguard".
6b. **Buffer-reuse contracts follow `append`.** An API that writes into a caller's slice should never overwrite `b[:len(b)]`; it writes into `b[len(b):cap(b)]` or a new slice and returns it (`b, err = r.ReadBytesAppend(b)`). A contract where `b`, `b[:0]` and `b[:cap(b)]` all behave the same is "error prone". Point to the stdlib helper that already does the job (`slices.Grow`, `bytes.Buffer`, `bufio.Reader.Discard`).
6c. **Pooled memory must not escape.** Exposing internally pooled memory (a global row pool, `Repool`) is "fertile ground for use-after-free problems since the application has no explicit information about how it should treat the value". First ask for measurements ("Do you have measures showing the effectiveness of this change?").
6d. **Let the library infer instead of adding a variant method.** If the library can compute something (rows start at repetition level 0, so row counts can be derived from values), the maintainer proposes that before accepting a parallel method; if the method is still needed, its name must not collide with an existing interface method (`WriteRowValues`, not a second `WriteRows` with a different signature).
7. **Semantics/correctness of the contract** (correctness beats everything): decode paths must honor what's in the file (timestamp units, not assume nanos); no implicit conversions between fundamentally different types (int <-> float); converting optional<->required must adjust levels; consistency with other writers (`Close` is idempotent and releases buffers, no new `closed` flag or `ErrClosed` var; export `Flush` too). Zero values should mean "not set". **Getters and accessors must not mutate the receiver**: a method named like a read (`LogicalType()`, `Schema()`, `File()`) must not write fields. Initialize in the constructor or return a computed value.
8. **Defaults**: pick the one that creates the fewest surprises (and the fewest GitHub issues), but keep existing behavior when changing it would surprise current users.
8b. **Hooks are interfaces, shaped to compose with the stdlib.** A function-typed config field (`GetIOReaderFromPath func(string) io.ReaderAt`) gets "What do you think about using an interface type here instead of a function?"; a destination for output gets an interface like `Name() string` + `io.Writer` "so we could use a `os.File` in the simplest cases".
8c. **Keep invariants instead of admitting `nil`.** If a change makes a value that was documented as never-nil (schema, row group) nullable, the maintainer asks for a placeholder value instead ("a placeholder schema value representing the empty schema? (kind of like `struct{}` in Go)"), and keeps panics for out-of-range indexing ("similar to indexing into an empty slice, the program should check for the number of row groups instead?"). Invalid inputs per spec (zero-size files) shouldn't be silently accepted.
8d. **Don't claim properties you can't guarantee.** For exported predicates (`IsAscending`, statistics, ordering) the safe answer under uncertainty is "unknown/false", not a convenient `true`; the maintainer asks "maybe we should assume that we don't know…?"
9. **Concurrency / lifecycle contract**: is the closer called at most once? who owns a buffer after return? For concurrent writers the maintainer reshapes toward an interface the existing type implements (`RowGroupWriter` returned by `BeginRowGroup`) and asks whether existing verbs (`Flush`) can replace new ones (`CommitRowGroup`).
10. **Spec divergence must be explicit.** When code in `format/` or the encoders deliberately departs from the Parquet spec or thrift IDL (e.g. forcing an optional field to always be written), the maintainer asks for a comment that says what diverges and why, rather than blocking.
11. **API-shape reviews when the author invites discussion** ("happy to discuss the API"): the maintainer answers with 3-5 bullet design questions, each a concrete trade-off: can the input be derived instead of passed (schema from the row groups' `Schema()`), naming after a stdlib analogue (`io.MultiReader` -> `MultiRowGroup(rowGroups ...RowGroup)`), what happens on mismatched inputs (panic?), and overlap with an existing API (`ConvertRowGroup`). **If the author listed open questions, answer each one** (quote or restate, then a direct answer). Don't pick only the most interesting.
12. **Constructors**: prefer variadic args like stdlib `Multi*` funcs; don't return an error for misuse (panic instead); never return a `nil` interface value that callers will dereference, return an empty implementation (`emptyRowGroup{}`).
13. **Policy checks**: Go version floor ("We promise support for the last two versions of Go"); unrelated changes ("Is this change related to the original issue?"); new behavior needs a test.

## Deciding the verdict

**Calibration first: the maintainer is more accepting than a checklist suggests.** On a change whose goal the maintainer agrees with, the first reply usually opens with agreement ("I'm down to always write the null count", "Overall no concerns about exposing this API, let's focus on figuring out the API shape") and then makes the *smallest* ask that makes the change safe or consistent. Don't escalate a concern to a redesign unless the shape is clearly wrong; if someone else in the thread proposed a better mechanism, the maintainer endorses it in one line and says why ("I like Jacob's proposal because it doesn't modify the behavior of the reader…").

- **Approve (often with an empty or one-line body)** when the addition is small, mirrors an existing shape, and doesn't change existing behavior: `SortingWriter.File()` because the other writers have it; `TimeAdjusted`/`TimestampAdjusted` constructors; a new `lz4.Fastest` level that leaves the default alone ("doesn't impact existing programs that may depend on the historical behavior, plus it is well tested 👍"); first-step schema support for a new spec type ("amazing contribution… let's keep the discussion going in #244"). The maintainer may approve and still leave 1-2 naming nits, or approve while asking whether an alternative exists ("I'm onboard with the change, tho I would like to ask a few questions to make sure there is no alternative before we add this new API").
- **Approve and experiment**: when the right abstraction isn't clear yet and the change is minimal ("for now let's merge this change and experiment further? A better design may become more obvious along the way.").
- **Ask (question, no redesign)** when one thing is unclear or one rule is violated: a name, a default, why the change is needed at all, a missing test, a Go-version bump.
- **Propose an alternative (COMMENT, not REQUEST_CHANGES)** when the shape breaks compatibility, duplicates an existing mechanism, introduces a one-off knob, or grows surface that an existing type/package could absorb. The maintainer sketches the alternative in Go and usually gives 1-2 options with a one-line trade-off ("The latter is the most backward-compatible").
- **Defer the redesign** on big or perf-motivated proposals: name the maintenance concern, say the maintainer will follow up, and sometimes open the maintainer's own PR with a different approach.
- The maintainer uses COMMENT reviews for design asks; REQUEST_CHANGES is rare. On a big PR from a regular: "I'm supportive of the approach" / "This is a really nice change", then a short numbered list of footprint reductions ("I have a hunch we could reduce the footprint a bit:").

## Calibration notes from the dev rounds

- **Stay inside the author's design.** The maintainer critiques the shape the PR proposes and suggests the nearest better shape; the maintainer rarely raises a second, orthogonal concern (spec field semantics, mutability of a field) that the author didn't touch. Predict one level of change, not a rewrite.
- **Change one thing.** If the proposal's syntax is fine except for one part (a boolean in a tag), the maintainer fixes that part and keeps the rest of the author's syntax (`timestamp(unit:local)` keeps the `:` the PR introduced). Don't also "fix" separators or neighbors.
- **Questions mean COMMENT, not APPROVE.** If there is a real semantic question on the first pass, the review is a COMMENT with the question(s); approvals come when nothing needs an answer. Approval with nits exists but is less common on first contact.
- **Internal perf/refactor PRs with no exported API**: expect several short inline questions, each about one risk: is the complexity worth it ("Did you notice that this was significantly improving memory reuse? … make sure it's worth the complexity"), does the sizing heuristic hold for nested/edge cases, is a now-redundant method removable, is a name misleading (`totalPools` sounds global; `numPoolBuckets`), and leftover cryptic comments.
- **Precision beats recall.** Predict the 1-2 concerns you are most sure of. Extra plausible concerns the maintainer did not raise (a typo, a speculative maintenance worry, a spec nuance) are the most common way to be wrong.
- **Apply the narrow rules only when they show up.** Getter mutation, answering the author's open questions, identifier consistency (`config` vs `cfg`), and paraphrasing comments are in scope when the PR actually has them. Don't hunt for them or invent a hit.
- **Don't re-litigate settled direction.** If the PR implements an approach the maintainer already set (the maintainer's own earlier PR, a prior thread), review only the delta; a big, benchmarked, well-documented PR that follows the maintainer's direction may get a single nit and then "Thanks for the contribution!".
- **New codec/encoding implementations** (a new `encoding/*` package) get an approval with "low hanging fruits" on memory reuse (retain buffers on the `Encoder`/`Decoder`, use `bytes.Buffer`), godoc rendering, and registering the encoding in the central table; not a design debate.
- **Readability of signatures**, even internal: unnamed `bool` results get "Can we name the return values?"

## Feature requests and API proposals in issues (no code yet)

- **Workaround with today's API first** when the request is an extension point into encoding or reflection: "The *supported* way to do this with parquet-go would be to represent your type as a `[8]byte` … This is less convenient … but it would work today." Then be candid about cost ("Adding interfaces to customize the marshaling … will likely prove difficult considering the complexity of the parquet encoding") and leave the door open ("I'm open to reviewing proposals").
- **Existing API that already does it** is the whole answer when there is one ("Have you tried `parquet.NewSchema("schema_name", parquet.SchemaOf(model))`?").
- **Generalize the request** along the natural axis: a `json` tag for maps/structs becomes "any value or even types that implement `json.Marshaler`/`json.Unmarshaler`".
- **Agree in one line and move** when it's an omission or clear misuse case ("I think the change make sense, panic should be caught in tests long before reaching production"); when the fix is small and the maintainer wants it, they often open the PR and links it ("I opened #398 which implements the suggested new struct tags").
- **Capacity and scope are stated honestly** for niche or legacy asks: "I'm always happy to add features that are useful to users, but I don't have much spare cycles … Would you be able to send a pull request?" (legacy formats: "this project is focused on the current version of the spec onward"). Don't diagnose on the maintainer's behalf.
- **Proposals that change a core interface** get a stdlib comparison and a non-API remedy: "what makes `parquet.Rows` different from `*sql.Rows` …? Would it be possible to create a linter rule …?" and the factual correction ("the program remains correct and the GC eventually reclaims memory").
- **New paradigms (iterators, range funcs)**: never replace core interfaces (`RowReader`, `ValueReader`); add wrappers that bridge to them, and weigh per-value overhead vs batching. Go-version questions get resolved by policy (last two Go versions; `GOEXPERIMENT` acceptable).

## Shape of the comment

- One concern per inline comment, anchored on the exported declaration it's about. Total API feedback is usually 1-3 comments; the single most important design question first.
- State the reason in one sentence tied to a principle or precedent, then a concrete proposal: a name ("how about calling this `EqualNodes`?"), a ```go sketch of the signature/type, or a ```suggestion block.
- Phrase as a question or "Let's …?" and leave room to disagree; accept good pushback. For consistency renames the maintainer often marks low conviction ("I don't have a strong feeling about this, just wanted to get your thoughts on it") and may offer the bigger alternative in a second comment ("Alternatively, we could expose the underlying `File`…").
- A rename ask is usually just the rename: "Let's name it `SetDictionary`?" Don't bolt on doc or test asks unless they're the actual problem.
- Point to prior PRs/issues that settled the same question (#74/#75 for schema options, #203 for `File()`).

## What the maintainer does not do in an API review

- No restating the PR, no list of everything the maintainer checked, no praise padding, no exhaustive nit list.
- No speculative redesign of parts the PR doesn't touch, no asks to rename unexported identifiers for style, no doc-polish demands unless the doc is wrong or the contract is ambiguous.
- No "add a test for X, Y, Z" checklists; a single "could we add a test that exercises this?" when tests are missing.
- The maintainer doesn't block a good contribution on taste; "your call" when it's the author's decision.
- Implementation nits (alloc in a loop, call `node.Type()` once, helper dedupe) do show up alongside API comments in the maintainer's reviews, but they are short and secondary; never let them displace the API question. The maintainer also flags comments that only paraphrase the code they sit on; they add noise and go stale.

## Calibrated exemplars (training set, verbatim excerpts)

- Break avoided with two options (pq #446):
  > I don't think we should break the API here, this method is likely to be depended on by client applications.
  > I would suggest two alternatives: [`ColumnIndexTo(r *format.ColumnIndex)` as a new method] [an extension interface, "we could just document this, maybe no need to add an exported type"] The latter is the most backward-compatible.
- Precedent from a prior PR (pq #218, `Writer.FileMetaData()`):
  > There's a relation with #203. In this other contribution we decided to go with exposing a `File() *File` method on the reader, maybe we can do the same here instead of only exposing the metadata?
- Name consistency (pq #217): "Since we already have `Equal(Value, Value) bool`, how about calling this function `EqualNodes` to keep it a bit more consistent?"
- Generalize the knob (pq #259): sketch of `WriterConfig.Encodings map[Kind]encoding.Encoding`, `DefaultEncodingFor`, `DefaultEncoding`, then "boolean configuration doesn't scale well, I'd like to have a solution that is a bit more general-purpose than just solving for a single use case."
- Default should be false (pq #496): "Could you rename this so that the default is false? For example, call it `PrefetchBloomFilters`"
- Smaller footprint (seg #249): "How about not exporting this interface an simply documenting it?" / "would it be meaningful to have the `io.ReaderAt` passed to `OpenFile` implement the other methods?" / "It's easier to revisit this decision down the line and introduce an explicit API than it would be to take away something we exposed."
- Misuse-prone signature (seg #87): "two boolean parameters which say nothing about what they are at the call site … consecutive arguments of same types also make it easy to mistakenly swap the parameters … Let me circle back on this with a proposal later today."
- Panic for registry misuse (pq #184, approved with a suggestion): `RegisterEncoding` panics on overriding a standard encoding or registering `NotSupported`, and returns nothing.
- Approve as-is (pq #282 `SortingWriter.File()`, pq #216 `TimeAdjusted`): empty approval.
- Maintenance cost (pq #455 custom thrift decoder): "I would like to find a balance where we don't have to take on the maintenance of such a large code surface area … I think there are changes we can make to the current model that would yield a lot of improvements already, I'll follow up."
- Reuse an existing wrapper (seg #287): "Instead of changing `Group`, would it work if we used the `Optional` wrapper?"
- Accepted break (pq #84): "It's a bit unfortunate that we have to introduce this breaking change, but I agree that the benefits outweigh the cost 👍 Could you add documentation to explain why the breaking change was introduced, and how applications are expected to adapt?"

## Output format when using this skill

Produce: (1) the exported-API delta in 1-5 bullets, (2) precedent found (with file/identifier), (3) verdict: APPROVE / ASK / ALTERNATIVE, (4) the draft comments (inline anchors + body), written with the voice skill. If posting is involved, follow the repo's posting rules; this skill never posts by itself.
