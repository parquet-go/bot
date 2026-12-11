# Verbatim exemplars by situation (hand-written comments only; eval/holdout threads excluded)

Source: parquet-go/parquet-go (P#) and segmentio/parquet-go (S#). Use them for rhythm and phrasing. Don't copy them verbatim.

## First reply to a bug report (issue by someone else) (77 in corpus)

**S#84** (2022-02-28, comment): *Panic while running tests*

> This should be fixed by https://github.com/segmentio/parquet-go/pull/72, feel free to reopen if you're still noticing the issue on the latest versions.

**S#366** (2022-10-11, comment): *integer overflow*

> Hello @thorfour, thanks for reporting the issue!
> 
> > This is caused due to the fact that the writer will cast a length without checking for integer overflow.
> 
> The parquet format defines the ordinal index of row groups as a [signed 16 bits integer](https://github.com/apache/parquet-format/blob/master/src/main/thrift/parquet.thrift#L842-L843), which effectively enforces a limit of 32K row groups per file. For compatibility with with parquet libraries, I believe we should avoid changing it to an unsigned type.
> 
> That being said, the parquet writer should enforce this limit and error if it is asked to produce more than 32K row groups in a single file instead of generating an invalid parquet file and triggering a panic.
> 
> As for other places, conversions to larger integer types should be valid (e.g. int32 => int64), but I agree we could add more checks for conversions to smaller types to ensure that we detect overflows as early as possible.
> 
> Let me know what you think!

**S#374** (2022-10-18, comment): *Missing data page header*

> Hello @RJKeevil and thanks for reporting the issue.
> 
> Would you be able to share a code snippet that reproduces the issue, or a copy of the file that triggers it?

**P#79** (2023-10-18, comment): *Corrupt parquet files due to overflow in UncompressedPageSize*

> Hello @stoewer, thanks for the amazing investigation!
> 
> The uncompressed page size should be controlled by `config.PageBufferSize`, although this is a target and not a hard limit, so it's possible to exceed 2GiB and overflow https://github.com/parquet-go/parquet-go/blob/main/writer.go#L597
> 
> The first change we should make is to error if the writer is asked to produce a page larger than 2GiB, so we never create a corrupted file. This should be done when we [write data pages](https://github.com/parquet-go/parquet-go/blob/main/writer.go#L1365) and when we [write dictionary pages](https://github.com/parquet-go/parquet-go/blob/main/writer.go#L1460).
> 
> The next change would be to allow a more graceful handling of the case where dictionaries grow too large. The Parquet specification says that pages of a column can be _downgraded_ to the PLAIN encoding when the dictionary exceeds a given limit. We haven't implemented this logic in parquet-go due to never having encountered this problem, but it could help in your case. Keep in mind that this kind of change will likely damage the performance of your readers if the dictionary grows too large and values stop being indexed.
> 
> What you could try on your end is lowering the [maximum number of rows per group](https://github.com/parquet-go/parquet-go/blob/main/config.go#L511-L525). A new dictionary page is created for each row group; lower …

**P#89** (2023-11-15, comment): *Add documentation about single row writes and compression*

> Hello @derekperkins, thanks for reaching out!
> 
> The problem you describe sounds more like a bug than a feature, the number of calls to WriteRows shouldn't influence how the writer creates and compress column pages.
> 
> Would you be able to submit a test that highlights the issue?

**P#82** (2023-11-15, comment): *`SortingWriter` only writes a single row group*

> Hello @suremarc, thanks for this amazing bug report!
> 
> @fpetkovski @gernest if you are able to take a look? I imagine the process here would be to turn the repro that @suremarc submitted into a unit test and figure out why the fix introduced the issue.

**P#119** (2024-04-15, comment): *columnPages.SeekToRow not work*

> Hello @forsaken628, thanks for reporting the issue!
> 
> After reviewing the code you linked, I believe you are correct, the condition is inverted and should be what you describe.
> 
> Would you be able to send a pull request adding a test and fixing the bug?

**P#153** (2024-08-14, comment): *Zero-values become null-values in optional columns*

> Hello @curio77, thanks for reporting!
> 
> This might be related to https://github.com/parquet-go/parquet-go/issues/154 (just a hypothesis, I haven't been able to confirm).

**P#449** (2026-01-22, comment): *Reader doesn't read Decimal values correctly.*

> Hello @cswank, thanks for reporting!
> 
> Do you think you could turn your code snippet into a unit test that reproduces the issue and submit a pull request with a fix?

**P#522** (2026-05-18, comment): *Optional `*string` allocations are reused across `Read` calls, silently corrupti*

> Thanks for reporting @zoobst, this should be fixed by https://github.com/parquet-go/parquet-go/pull/524

## Answering a usage question (21 in corpus)

**S#132** (2022-04-17, comment): *Is there a way to get the file schema?*

> Agreed, I opened #142 to add this functionality.

**S#368** (2022-10-10, comment): *Occasional `bad use of unsafe.Pointer?` panics during GC*

> Hello @joe-elliott, thanks for reporting!
> 
> Would you happen to know if the issue occurs when your application is built with with `-tags purego`?

**S#384** (2022-10-31, comment): *Can I get Statistics DistinctCount from a Parquet column?*

> > HLL structures can be merged, FWIW, if we do ever implement this.
> 
> This is true, we can use a HLL to generate the original distinct count, but we don't have any ways to record it in the parquet file. Ideally the parquet format specification would describe how to store a HLL for each column chunk, but this does not exist yet.
> 
> At this time, I believe that it would be preferable to implement this on the application side.

**S#410** (2022-11-17, comment): *Question: How can stats get added to row group columns?*

> Hello @rcaught 
> 
> parquet-go currently does not generate column stats but this could be added to the library.
> 
> We always welcome contributions, would you have time to submit a pull request which adds this feature?

**P#43** (2023-07-31, comment): *How to keep columns order definition ?*

> Ah, I realize I may have closed this a bit prematurely, @ocordeiro let me know if the provided answer does not address your issue, we can reopen and discuss further!

**P#49** (2023-08-03, comment): *set the compression algorithm when using NewGenericWriter?*

> parquet-go does support setting a default compression algorithm on writers as well https://pkg.go.dev/github.com/segmentio/parquet-go#Compression
> 
> With this option, compression defaults to the configured codec for columns that had no compression explicitly set in their schema.

**P#76** (2023-10-08, comment): *Return error instead of panic?*

> Hello @hangxie, thanks for starting this conversation.
> 
> In the search link you shared, many of the results are in test files, in which we can keep the panics as they would never impact programs in production.
> 
> In the library, panics should be triggered for misuse of the APIs; for example, values out of valid ranges, invalid use of struct tags, etc...
> 
> Would you have a specific example of a case where the library panics due to an error that should have been handled by the application?

**P#175** (2024-10-14, comment): *NewReader doesn't read anything, but also  doesn't return an error !?*

> Hello @janpfeifer, thanks for reaching out!
> 
> You need to specify the fields of your struct that map to parquet columns using the `parquet` struct tag as described in these examples: https://pkg.go.dev/github.com/parquet-go/parquet-go#Schema
> 
> Let me know if that was useful!
> 
> > but the API and lack of documentation doesn't help
> 
> I would love to hear more about the type of documentation orAPI changes that would have helped you here.

**P#179** (2024-12-22, comment): *Question: How to iterate down to pages and skip? *

> Hello @incognick 
> 
> > If I use the parquet.File, I can skip row groups and then find what pages I want to skip but I'm getting stuck there. The timeChunk.Pages() returns an iterator over the pages which deserializes the header for each page. Is there a way to skip directly to the page I want to scan?
> 
> I believe what you're looking for is using the column and offset indexes:
> - https://pkg.go.dev/github.com/parquet-go/parquet-go#ColumnChunk.ColumnIndex
> - https://pkg.go.dev/github.com/parquet-go/parquet-go#ColumnChunk.OffsetIndex
> 
> These are sections of the parquet file that encode information about page location, and you can use to skip directly to the rows that you are interested in.

**D#418** (2026-01-05, discussion_comment): *Support for automatic snake_case column names when writing protobuf-generated go*

> Hello, thanks for reaching out!
> 
> There is no builtin was but that seems like a useful default. 
> 
> To rephrase, you would want the protobuf struct tags to be used to specify the column names instead of the Go struct field names, is that right?
> 
> Feel free to send a pull request for this feature and I'll merge it in.

## Feature request response (24 in corpus)

**S#144** (2022-04-16, comment): * Support for maintaining datasets in hive style partition format*

> Hello @himanshpal, thanks for starting this discussion!
> 
> While I agree with the high value of creating interoperability with existing systems, the changes you suggest seem to be quite broad in scope, careful design and maintenance considerations are required to ensure we would build effective solutions that we can maintain long term.
> 
> As a starting point, would you be able to provide documentation and/or datasets that would highlight the goals of the requests you brought up?

**S#193** (2022-06-01, comment): *Add a way to select `bytestreamsplit` in parquet struct tag*

> You are correct, thanks for the report, I submitted a PR to address.

**S#213** (2022-06-08, comment): *Support for TIMESTAMP_MICROS?*

> Thanks for opening the issue!
> 
> This does look like an improvement we could make indeed, we don't yet have the ability to declare the precision of timestamp on struct tags.

**S#302** (2022-08-10, comment): *GenericWriter doesn't support maps*

> Do you have a code snippet and full stack trace to share?

**S#310** (2022-08-23, comment): *Add ability to provide schema name*

> Have you tried something like this?
> 
> ```go
> schema := parquet.NewSchema("schema_name", parquet.SchemaOf(model))
> ```

**P#44** (2023-07-31, comment): *Support for protobuf messages*

> Hello @folbricht-stripe, thanks for starting this conversation!
> 
> I agree that support for protobuf types would be extremely useful, which is also related to https://github.com/parquet-go/parquet-go/issues/20
> 
> This is an open-source project, and we always welcome contributions. Would you happen to be able to contribute to this feature?

**P#50** (2023-08-07, comment): *[PowerBI] Yet implemented: Unsupported encoding.*

> Thanks for highlighting that issue with clickhouse. 
> 
> Delta length encoding is defined as the default for strings in the parquet spec, and it seems that there is intent to address the issue on the clickhouse side, so I wouldn't recommend to change behavior here, especially considering we don't know what other issues it might cause to programs that depend on the current behavior.

**P#83** (2023-10-27, comment): *Allow opening a single RowGroup*

> Hello @fpetkovski, thanks for opening this discussion!
> 
> I agree this improvement would be useful; maybe an alternative would be to figure out how to lazily parse the page index when it is first accessed instead of on open, so the application only pays for what it uses. What do you think?

**P#112** (2024-03-03, comment): *Allow delta encoding on time.Time*

> That sounds like a good feature to add, thanks for making the suggestion @infogulch 👍 
> 
> Would you have cycles available to contribute this change to the project?

**P#258** (2025-03-12, comment): *Feature request: configuration for the default encoding type*

> Hello @hbernardo, thanks for opening an issue!
> 
> I think that's a good idea, we allow configuring the default compression codec already, so it would fit well to add configuration for the default encoding.
> 
> One detail to flesh out would be how to define it per column type, because even if PLAIN works on all columns, all other encodings are specific to a subset of column types.
> 
> Would you be able to submit a pull request to contribute the feature?

## Inline review comment (216 in corpus)

**S#1** (2020-10-03, review_comment, schema.go): *Copy from centrifuge-traces*

> How about getting rid of this type and just declaring the argument type in the signature of `Walk`?

**S#115** (2022-04-06, review_comment, type.go): *Add new decimal primitive type*

> This might be a simpler form of the same behavior?
> ```suggestion
> 	case Int32, Int64, FixedLenByteArray:
> ```

**S#138** (2022-04-13, review_comment, column_index.go): *Core multi-page column index support*

> Is the reasoning that it is safe for this to be in ascending order because there is only one page?
> 
> I'm also wondering whether it would be the right decision to make, maybe we should assume that we don't know what the order is if there is a single page?

**S#133** (2022-04-14, review_comment, multirowgroup.go): *Expose concatenation of row groups as MultiRowGroup*

> To follow the naming schema of other files, this one should probably be renamed to `multi_row_group.go`.
> 
> Alternatively, the code could also be homed in `row_group.go`, up to you!

**S#133** (2022-04-14, review_comment, multirowgroup.go): *Expose concatenation of row groups as MultiRowGroup*

> To follow the naming scheme of functions with similar purpose:
> ```suggestion
> func compatibleSchemaOf(rowGroups []RowGroup) (*Schema, error) {
> ```

**P#164** (2024-08-26, review_comment, column_buffer.go): *Enable parquet package support on s390x*

> Rather than repeating the if/else branches everywhere, could we factor the offset value into a constant with a different value depending on the target architecture?
> 
> ```go
> //go:build s390
> ...
> const offsetOfModelU64 = unsafe.Offsetof(model.u64)
> ```
> ```go
> //go:build !s390
> ...
> const offsetOfModelU64 = unsafe.Offsetof(model.u64)
> ```
> ```go
> col.writeValues(makeArrayValue(values, offsetOfModelU64), columnLevels{})
> ```

**P#168** (2024-09-23, review_comment, file.go): *Use atomic pointer for column and offset indexes, so they can be lazily populate*

> Supposedly we could get away with `Store` here instead of `CompareAndSwap`, since the content of the file would result in creating equivalent data structures in memory.

**P#168** (2024-09-23, review_comment, column_index.go): *Use atomic pointer for column and offset indexes, so they can be lazily populate*

> How about making this a function since we never access the receiver?
> 
> ```go
> func nullPage(index *format.ColumnIndex, i int) bool {
>     return len(index.NullPages) > 0 && index.NullPages[i]
> }
> ```

**P#495** (2026-04-08, review_comment, file.go): *handle 0-row row groups with empty page index in SeekToRow*

> ```suggestion
> 		if len(pages) == 0 {
> 			// A 0-row row group may still carry an OffsetIndex with no
> 			// page locations. Seeking to row 0 is valid in this case;
> 			// the subsequent ReadPage will return io.EOF.
> 			if rowIndex == 0 {
> 				f.skip = 0
> 				return nil
> 			}
> 			return ErrSeekOutOfRange
> 		}
> ```

**P#547** (2026-06-25, review_comment, compare.go): *perf: specialize single-column row comparator to bypass interface dispatch*

> It looks like this case could be folded into the one above.
> 
> More generally, all cases that use bytes.Compare could be combined into one.

## Inline suggestion block (41 in corpus)

**S#1** (2020-10-03, review_comment, reflect.go): *Copy from centrifuge-traces*

> To follow the naming model of `reflect.ValueOf`, maybe rename?
> ```suggestion
> func SchemaOf(v interface{}) *Schema {
> ```

**S#133** (2022-04-14, review_comment, multirowgroup.go): *Expose concatenation of row groups as MultiRowGroup*

> This should return a non-nil value, otherwise we are creating fertile ground for application to trigger panics dereferencing nil pointers:
> ```suggestion
> 		return emptyRowGroup{}, nil
> ```

**S#387** (2022-10-30, review_comment, type.go): *Refactor assigning Parquet values to Go values*

> Same suggestion as above:
> ```suggestion
> 		dst.SetBytes(copyBytes(v))
> 		return nil
> ```

**S#393** (2022-10-30, review_comment, type.go): *Convert values between Parquet logical types*

> How about having a generic check that the kinds match at least for cases where we don't have conversion rules yet?
> 
> ```suggestion
> 	return val, checkTypeKindEqual(t, typ)
> ```
> 
> ```go
> func checkTypeKindEqual(to, from Type) error {
> 	if to.Kind() != from.Kind() {
> 		return fmt.Errorf("cannot convert from parquet value of type %s to %s", from, to)
> 	}
> 	return nil
> }
> ```

**S#418** (2022-12-05, review_comment, schema.go): *Enable backward compatible map reads*

> How about moving the logic to the `deprecated` package so we don't have to export the sentinel interface used to determine the type?
> ```suggestion
> 		if deprecated.IsMap(t) {
> ```

**P#269** (2025-05-05, review_comment, page.go): *AsyncPages: Stop reading after err*

> ```suggestion
> 		p.err = fmt.Errorf("unrecoverage error returned by SeekToRow: %w", err)
> ```

**P#269** (2025-05-05, review_comment, page.go): *AsyncPages: Stop reading after err*

> ```suggestion
> 	if err == io.EOF || errors.Is(err, ErrSeekOutOfRange) { // FilePages can return ErrSeekOutOfRange but this is recoverable
> ```

**P#432** (2026-01-08, review_comment, tags.go): *Use protobuf tag names as parquet column names by default*

> ```suggestion
> 	for part := range strings.SplitSeq(protoTag, ",") {
> ```

**P#488** (2026-03-18, review_comment, writer_test.go): *feat: configuration option to defer bloom filters to end of file*

> ```suggestion
> 		parquet.DeferredBloomFiltersBuffers(parquet.NewBufferPool()),
> ```

**P#495** (2026-04-08, review_comment, file.go): *handle 0-row row groups with empty page index in SeekToRow*

> ```suggestion
> 		if len(pages) == 0 {
> 			// A 0-row row group may still carry an OffsetIndex with no
> 			// page locations. Seeking to row 0 is valid in this case;
> 			// the subsequent ReadPage will return io.EOF.
> 			if rowIndex == 0 {
> 				f.skip = 0
> 				return nil
> 			}
> 			return ErrSeekOutOfRange
> 		}
> ```

## Review summary requesting changes / commenting (18 in corpus)

**P#61** (2023-09-19, review/COMMENTED): *Use one page buffer per column rather than one buffer per page*

> A trade off we're making with this change is in the case of using in-memory buffers, the program will need large regions of contiguous memory whereas historically the data would be sliced into pages; this likely will result in higher memory utilization and more memory waste since the column size.
> 
> I don't think it's necessarily a reason to avoid making this change, but it would probably be useful to document on the `NewBufferPool` function, and maybe a follow up could be to implement a paged memory buffer to use memory more effectively.

**P#73** (2023-10-13, review/COMMENTED): *add support for field id*

> Do you know if parquet tools show the field ID in their text representation?
> 
> If that's the case, we should match this behavior and update [`parquet.PrintSchema`](https://github.com/parquet-go/parquet-go/blob/main/print.go#L13-L125).

**P#166** (2024-08-31, review/COMMENTED): *Fix bug where list fields don't report their logical type correctly*

> Thank you so much for the fix!
> 
> Would you be able to contribute a simple test that ensures that the new code path is exercised and that we won't introduce regressions?

**P#203** (2025-01-12, review/COMMENTED): *reader: Add ability to read back Key Value metadata*

> Taking another look at this; I'm concerned that this change might introduce inconsistencies in the API that make it easy to get wrong.
> 
> For example, some readers are created from files, but other readers are created from row groups, in the latter case the key/value metadata won't be available so `Lookup` would always return nothing, even if the row group came from a file that contained metadata.
> 
> Exposing some of the `File` method on readers, but not others, is also a source of inconsistencies; and trying to maintain a consistent API between the two will add development overhead and will diverge over time.
> 
> I'm usually leaning towards accepting new APIs because I want the package to be useful, but in this case I'm worried the cost balance might be a bit off.
> 
> I would like to ask if you could solve your problem by first opening the file (the `parquet.File` has access to the key/value metadata), and then constructing your readers from it?
> 
> Alternatively, I would be more in favor of exposing `File() *File` method on the reader types to expose the underlying file. In some cases the method might return `nil` (e.g., if the reader wasn't created from a file), but that seems more scalable and less error prone overall.
> 
> Let me know what you think!

**P#247** (2025-02-24, review/COMMENTED): *Don't allow a schema with zero columns*

> Could we add a very simple test that ensures we panic when creating a writer with a type that has no exported fields?
> 
> I think I'm on board with the change since we are already panicking, this will fail faster and with a more descriptive error.

**P#269** (2025-04-22, review/COMMENTED): *AsyncPages: Stop reading after err*

> If I'm understanding, we're calling either SeekToRow or ReadPage on the underlying Page after it returned io.EOF and that's causing the kind of reuse that invalidates the state?
> 
> The fix is meaningful to me, tho I wonder if we could handle it more simply by checking for io.EOF after the select?
> 
> If FilePage gets corrupted when used after io.EOF, it seems worth fixing too, but totally OK if we focus on one problem at a time. 
> 
> I don't have concerns, if our tests pass then that's the extent of our promises regarding backward compatibility 👍 and you've added a test to verify the previously untested behavior, thanks for that!

**P#280** (2025-05-05, review/COMMENTED): *fix: group nodes equal when fields not sorted*

> That's a really elegant way of addressing the issue 👏

**P#448** (2026-01-22, review/COMMENTED): *Add .CLAUDE.md for AI assistant context*

> Thanks a lot for the contribution!

**P#457** (2026-02-21, review/COMMENTED): *Only read the `repetition_type` of non root column in `Column.setLevels`*

> Thanks for submitting this change.
> 
> Could you add a test as well to ensure that we don't introduce a regression in the future?

**P#495** (2026-04-08, review/COMMENTED): *handle 0-row row groups with empty page index in SeekToRow*

> Thanks for submitting this fix!
> 
> I left one comment, I believe we need to reset the `skip` field before returning when `rowIndex == 0`.
> 
> Let me know if you have any questions.

## Approval body (124 in corpus)

**S#79** (2022-03-18, review/APPROVED): *Optional dict column buffer page panic*

> Thanks for the fixes 🙌

**S#269** (2022-07-13, review/APPROVED): *Add json tag*

> Thanks!

**P#92** (2023-11-21, review/APPROVED): *Fix column index reuse*

> thanks for the fix 🙌

**P#252** (2025-02-26, review/APPROVED): *Expand make format with modernize*

> Love it 👏

**P#292** (2025-05-31, review/APPROVED): *Fix #275 (panic after writer reset with multiple row groups)*

> Thanks for the fix!

**P#317** (2025-08-18, review/APPROVED): *Support tags for list elements*

> Thanks for the contribution!

**P#490** (2026-04-08, review/APPROVED): *fix(rle): raise maxSupportedValueCount to match Parquet spec limit*

> Thanks for the fix!

**P#514** (2026-04-28, review/APPROVED): *Fix optional list element writing for generic writer reflection path*

> Nice! Thanks fro the fix!

**P#533** (2026-06-04, review/APPROVED): *feat: add BE128/UUID direct read and write interfaces*

> Nice addition, thanks for the contribution!

**P#576** (2026-07-21, review/APPROVED): *Fix index out of range panic in multiColumnChunk.OffsetIndex on merged row group*

> Nice fix, thanks!

## PR conversation comment on contributor PR (105 in corpus)

**S#315** (2022-08-29, comment): *Add guard code in sparse array `offset()`*

> We merged https://github.com/segmentio/parquet-go/pull/323 as the fix which should have addressed the original issue.
> 
> Thanks a lot for reporting and your contributions in the investigation, please let me know if you are still experiencing this problem with the latest version of parquet-go.

**S#354** (2022-09-29, comment): *Feature: Leveled buffers*

> We have some internal tests in places where it makes sense, feel free to add more if you think they are useful 👍

**P#84** (2023-11-21, comment): *Lazy-load column index*

> Cool, let's keep things as-is and ship this change 👍

**P#61** (2024-04-15, comment): *Use one page buffer per column rather than one buffer per page*

> @thorfour, let us know when we can merge this!

**P#164** (2024-10-10, comment): *Enable parquet package support on s390x*

> Closing in favor of #173, the commits retained authorship so the contribution should be rightfully attributed to both of you @Vishwanatha-HD and @pavolloffay

**P#95** (2024-12-22, comment): *List-type columns are able distinguish between nil and empty slice*

> Related https://github.com/parquet-go/parquet-go/pull/197

**P#297** (2025-11-01, comment): *Pool buffers for optional column writer*

> Closing because the changes have been integrated in #347

**P#367** (2025-12-03, comment): *Always write Statistics->NullCount*

> I like Jacob's proposal because it doesn't modify the behavior of the reader in the way that adding a `required` tag does.

**P#443** (2026-01-17, comment): *[Fix #225] Update SortingWriter global sorting when Flush is called multiple tim*

> Looks like you're missing a `make format`.
> 
> I'll merge this weekend and format on `main` if you don't get to it first!

**P#557** (2026-08-10, comment): *feat: immutable parquet.Footer with ReadFooter and the WithFooter open option*

> I think this includes changes from #556, do you mind rebasing now that it's merged?

## Closing (30 in corpus)

**S#452** (2022-12-13, comment): *Transform*

> Closing in favor of https://github.com/segmentio/parquet-go/pull/453

**P#164** (2024-10-10, comment): *Enable parquet package support on s390x*

> Closing in favor of #173, the commits retained authorship so the contribution should be rightfully attributed to both of you @Vishwanatha-HD and @pavolloffay

**P#291** (2025-10-27, comment): *Error on MacOS while using parquet-go as a dependency of bigquery-emulator*

> I'm going to close this issue since it appears that the latest versions have a fix and the dependent repository has a pull request opened to update parquet-go.

**P#266** (2025-12-09, comment): *search: fix bug in binary search on overlapping page bounds*

> Closing in favor of #349

**P#196** (2025-12-10, comment): *Files with boolean DICT fields incompatible with other tools*

> I'm going to close, the fix here is to remove the `dict` struct tag from the field.

**P#136** (2025-12-10, comment): *Raw read into `map[string]any`*

> I'm going to close due to inactivity and because there is a workaround with `GenericReader`.

**P#75** (2026-03-09, comment): *add basic ProtobufTagProvider*

> Closing due to age and inactivity.

**P#48** (2026-03-09, comment): *Add minimal support for writing 8-bit values*

> Closing in favor of https://github.com/parquet-go/parquet-go/pull/482

**P#47** (2026-03-09, comment): *Support reading with schemas and nested map values*

> Closing in favor of https://github.com/parquet-go/parquet-go/pull/475, thanks for your original contribution!

**P#398** (2026-03-09, comment): *Add support for integer size struct tags*

> Closing in favor of https://github.com/parquet-go/parquet-go/pull/484

## Replying on own PR (to reviewers) (317 in corpus)

**S#66** (2022-02-15, comment): *[O11Y-217] always use int64 to represent row indexes*

> > I see a bunch of casting like int64(len(...)). I'd expect that value to be at most the maximum value of int. When int is only 32 bits, isn't the program still not going to be able to handle sets of more than 2B values?
> 
> On 32 bits systems, I would expect that the maximum memory addressable by a program would be 2GiB, so it wouldn't be possible to create slices which exceed the available memory.

**S#146** (2022-04-18, review_comment, dictionary.go): *support pages with unknown bounds*

> @lmarburger I believe this escaped the tests you added in https://github.com/segmentio/parquet-go/pull/138, we might not be validating cases with dictionary pages.

**S#140** (2022-04-20, review_comment, column_mapping.go): *support unordered columns*

> I think I was more concerned that the visual impact will be felt when displaying 10-20 columns, beyond hundreds this format is likely the wrong tool and if the alignment is inaccurate it's not the worst part of the experience anyways.

**S#217** (2022-06-08, review_comment, page_values.go): *Optimize UUID types*

> I made a few changes to use the `makeValue` method of page types instead of repeating the assignment of column index here.

**S#223** (2022-06-09, review_comment, encoding/encoding_test.go): *Internal bits remove unused code*

> "len" here is the length of the values in bits, as returned by `bits.Len*` functions in the standard `math/bits` package, I wanted to express the "maximum of all bits.Len in the list of int32".
> 
> Would you have a suggestion for a different name?

**S#242** (2022-06-16, review_comment, README.md): *Update documentation + add convenience APIs*

> Yes, `RowType` is whatever type the application wants to use since it's a generic.
> 
> Which do you think would be better:
> 
> - define `RowType` once in the first example
> - define it every time (maybe fills the example with a lot of redundant and not very relevant info)
> - use a more generic name like `[T]` of `[...]` to specify that this part of the code is not relevant to the example

**S#426** (2022-12-05, review_comment, search.go): *add parquet.RowBuffer*

> Moved to `compare.go`.

**S#440** (2022-12-08, review_comment, buffer.go): *Reduce memory wasted by buffer pooling*

> I think it's fine to keep for parity with `bufferPoolBucketIndexAndSizeOfGet`, it's computed anyways so there's no harm in returning it (besides maybe a bit of cognitive overhead for whomever will look at this code).
> 
> Thanks for pointing it out tho!

**P#340** (2025-10-29, comment): *Fix merge column ordering*

> I tested this in production for a few days and its fixed data corruption issues, didn't notice any regressions.

**P#398** (2026-03-09, comment): *Add support for integer size struct tags*

> Closing in favor of https://github.com/parquet-go/parquet-go/pull/484

## Release / version talk (17 in corpus)

**S#161** (2022-04-29, review_comment, file.go): *Optimize file reader memory footprint*

> I've added `Close` methods on types that act as streams/readers, for example in this case the `parquet.Pages` interface is defined as:
> ```go
> type Pages interface {
>     PageReader
>     io.Closer
> }
> 
> type PageReader interface {
>     ReadPage() (Page, error)
> }
> ```
> I'm under the impression that this is a common pattern, it reminds of `io.ReadCloser` for example. Closing the reader helps release resources, but it also acts as a mechanism to interrupt the stream, where after a call to `Close` the reads will return `io.EOF`.
> 
> What do you think?

**P#84** (2023-11-16, review_comment, column_chunk.go): *Lazy-load column index*

> So far I think we've only used the auto-generated changelog that github produces in each release; those tend to be heavy weight time investment that personally I cannot allocate for now, so an ad-hoc option when there is a breaking change is a bandaid for it :) So far those have been rare, I'm hoping we can keep it this way 🤞

**P#138** (2024-07-01, comment): *test failed on go tip*

> Fixed by https://github.com/parquet-go/parquet-go/releases/tag/v0.23.0 !

**P#224** (2025-01-29, comment): *add Size() method to GenericWriter*

> We're due to tagging a new release soon 👍

**P#315** (2025-12-10, comment): *release for #151*

> This was released in v0.26.0

**P#468** (2026-02-23, comment): *GenericReader corrupts boolean values when file schema differs from Go struct sc*

> Awesome to hear, thanks for verifying!
> 
> I'm going to tag a new release so `go mod` picks up those fixes automatically.

**P#468** (2026-02-23, comment): *GenericReader corrupts boolean values when file schema differs from Go struct sc*

> https://github.com/parquet-go/parquet-go/releases/tag/v0.28.0

**P#456** (2026-02-25, comment): *Fix DataPageV2 crash when dictionary falls back to plain*

> Hello @meijies, have you tried v0.28.0? it should have a fix to handle reading files that were suffering from this issue.

**P#519** (2026-05-18, comment): *Add support to write Parquet files with NULL type columns (#517)*

> Here you go https://github.com/parquet-go/parquet-go/releases/tag/v0.30.0

**P#543** (2026-06-21, comment): *version limit*

> Hello @lekeeith 
> 
> We support the last two stable versions of Go, 1.25 and 1.26, the go.mod hasn't been updated yet but generally we should update it in the next coming releases.
> 
> The last update was made in https://github.com/parquet-go/parquet-go/pull/336, I don't remember why we updated the version, it was probably just an automated change through `go mod`.
> 
> Patch versions only ensure that bug fixes are present in your Go tool chain, is it possible for you to update to a later version of Go to acomodate?

## Long design explanation (>150 words) (27 in corpus)

**S#80** (2022-02-25, comment): *minimize in-memory overhead of page indexes*

> > Is it worth using https://github.com/orijtech/structslop to optimize the order that we put the fields in each struct?
> 
> I don't think we have a lot of room for optimization here, most of the memory is going to be held in the backing array of slices, and the fields are made of types that already align well (no small types interleaving larger ones, etc...).
> 
> > Can we open a ticket? It seems like they should at least say one way or another what the treatment is.
> 
> That seems like the right thing to do, I'll have to familiarize myself with the issue submission process for parquet-format (it doesn't seem to use Github issues).
> 
> > I'm confused about this. Wouldn't we still need to store which pages specifically are null?
> 
> Yes, I think I wanted to relate to the fact that they are arrays of 64 bits integers in the thrift definition, but that seems larger than necessary. I don't know why it was defined as int64 rather than int32 since the same values are represented with 32 bits integers in other places. Maybe they anticipated to use the column index structures for aggregates as well (where it may need more than 32 bits to represent the null counts then).
> 
> > This plus the added complexity make me think maybe we should wait until we deploy this and have a better sense of the size savings + access patterns to decide if it's worth it to do this.
> 
> I don't know if the access pa …

**S#226** (2022-09-06, comment): *Improve throughput of file merges*

> Further work on this issue is starting to yield diminishing returns, I'm going to close it and will open follow ups when we have more data to determine the further changes to focus on.
> 
> Snapshot of the benchmark results from 5bd5f6114638a749b9326aaf4ea5a6ea90cc9cf4
> ```
> name                                                     time/op
> MergeFiles/BOOLEAN/groups=2,rows=20000                   17.0µs ± 0%
> MergeFiles/INT32/groups=2,rows=20000                     7.26µs ± 0%
> MergeFiles/INT64/groups=2,rows=20000                     7.82µs ± 0%
> MergeFiles/INT96/groups=2,rows=20000                     32.1µs ± 1%
> MergeFiles/FLOAT/groups=2,rows=20000                     6.34µs ± 1%
> MergeFiles/DOUBLE/groups=2,rows=20000                    6.77µs ± 1%
> MergeFiles/BYTE_ARRAY/groups=2,rows=20000                11.9µs ± 2%
> MergeFiles/FIXED_LEN_BYTE_ARRAY/groups=2,rows=20000      7.59µs ± 1%
> MergeFiles/STRING/groups=2,rows=20000                    8.16µs ± 0%
> MergeFiles/STRING_(dict)/groups=2,rows=20000             7.21µs ± 3%
> MergeFiles/UUID/groups=2,rows=20000                      15.9µs ± 0%
> MergeFiles/DECIMAL/groups=2,rows=20000                   6.78µs ± 0%
> MergeFiles/AddressBook/groups=2,rows=20000                176µs ± 0%
> MergeFiles/one_optional_level/groups=2,rows=20000        10.5µs ± 0%
> MergeFiles/one_repeated_level/groups=2,rows=20000        92.2µs ± 0%
> MergeFiles …

**S#374** (2022-10-19, comment): *Missing data page header*

> I ran the program you provided and the file appears to be readable by the standard `parquet-tools` program:
> 
> ```
> $ parquet-tools schema results.parquet
> message JsonParquet {
>   required binary json (STRING);
> }
> ```
> ```
> $ parquet-tools meta results.parquet
> file:        file:/private/tmp/test/results.parquet
> creator:     github.com/segmentio/parquet-go version 0.0.0(build acc0bae1e2e0)
> 
> file schema: JsonParquet
> --------------------------------------------------------------------------------
> json:        REQUIRED BINARY L:STRING R:0 D:0
> 
> row group 1: RC:998001 TS:215612542 OFFSET:4
> --------------------------------------------------------------------------------
> json:         BINARY UNCOMPRESSED DO:0 FPO:4 SZ:215612542/215612542/1.00 VC:998001 ENC:DELTA_LENGTH_BYTE_ARRAY ST:[no stats for this column]
> ```
> ```
> $ parquet-tools dump results.parquet
> row group 0
> --------------------------------------------------------------------------------
> json:  BINARY UNCOMPRESSED DO:0 FPO:4 SZ:215612542/215612542/1.00 VC:998001 [more]...
> 
>     json TV=998001 RL=0 DL=0
>     ----------------------------------------------------------------------------
>     page 0:   DLE:RLE RLE:RLE VLE:DELTA_LENGTH_BYTE_ARRAY ST:[no stats [more]... VC:26973
>     page 1:   DLE:RLE RLE:RLE VLE:DELTA_LENGTH_BYTE_ARRAY ST:[no stats [more]... VC:26973
>     page 2:   DLE:RLE RLE:RLE VLE:DELTA_LENGTH_B …

**P#43** (2023-07-31, comment): *How to keep columns order definition ?*

> Hello, thanks for opening the issue!
> 
> As you may have noticed, `parquet.Group` is a map type, which is why you can declare the column names as string keys. Maps in Go do not have any concept of ordering, the order of keys is even explicitly randomized when iterating so that does not allow for maintaining the order of columns. To ensure that the behavior remains deterministic, parquet-go sorts the column names of a `parquet.Group`.
> 
> However, column order can be retained when constructing a schema from a struct type instead of a `parquet.Group`. In your example, it would mean modifying the code to:
> ```go
> type schemaType struct {
>   C string
>   B string
>   A string
> }
> schema := parquet.NewSchema("runtime_schema", new(schemaType))
> ```
> 
> I don't know how this is used in the rest of your application, if neither of those trade-offs are useful to your use case, you might want to look at providing a custom implementation of the `parquet.Node` interface which allows you to gain finer grain control over the ordering of columns. If you do end up taking this approach, you could submit a pull request to integrate this feature to parquet-go.
