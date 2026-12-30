# Release notes

## 0.4.2

Use **0.4.2** with **Rider 2026.3.2.1 on Windows, build `RD-263.9005.134`**. If you are staying on Rider 2026.3.2 (`RD-263.9005.99`), keep 0.4.1.

This compatibility update changes the required Rider build and SDK download location. The RD model, generated protocol and all ten tools are unchanged. Existing MCP calls need no changes.

An independent build reproduced the plugin ZIP tested in Rider. All 27 tasks ran offline with cached dependencies. Six isolated checks passed, including 57 downloader cases. Plugin Verifier 1.411 reported **Compatible**.

In Lyra, 39 calls exercised all nine read-only tools. The standard suite passed all 64 assertions. The known `UActorComponent::EndPlay` summary discrepancy recurred. The direct override was correct, but its signature, navigation and declaration count differed from inspection. Use `resharper_cpp_inspect_symbol` at the returned location to confirm those details. [Validation record](docs/VALIDATION.md)

## 0.4.1

For **Rider 2026.3.2 on Windows, build `RD-263.9005.99`**. This update retains all ten tool names, inputs and the existing RD protocol.

- Inspect a supported C++ method to see whether it is virtual, pure virtual or final. These string fields keep `"unknown"` when a reliable inheritance model is unavailable. Inspection now runs in a cancellable background read action.
- Find references to a variable or field to see Rider's static `read`, `write` or `read_write` classification on supported expressions. Other uses keep `unknown`. A mutable reference can count as combined access. Check the source before inferring a runtime write.
- Reference pages extract context only for returned positions. Long snippets follow the matched column. Each page still runs the full search.
- Unexecuted queries omit the mapped total. Missing physical declarations or definitions can make a returned symbol partial even when another location is available. Inspection uses the same positions for counts and arrays.
- Registration now requires fresh C++ evidence after a project-model write. An accepted item without verified readiness stays pending. Local failure logs record only the number of parent candidates.
- The backend component requires Rider's C++ and daemon zones. Diagnostic ordering now distinguishes tied messages and compiler IDs, and mapping preserves cancellation.
- When building from source, `build.ps1` prevents the .NET SDK from adding a checkout's local tools directory to your user PATH during first use. It leaves existing PATH entries untouched.

The installed package passed 64 assertions in 30 Lyra regression calls. Eight additional calls brought the total to 38 across all ten tools. The first reference query produced a 1.506-second main-thread warning during preparation. The independent build reproduced the plugin ZIP, and Plugin Verifier 1.411 reported **Compatible**. Review the [tool reference](docs/TOOLS.md) and [validation record](docs/VALIDATION.md) for supported cases and remaining limitations.

## 0.3.26

Use **0.3.26** with **Rider 2026.3.2 on Windows, build `RD-263.9005.99`**. For Rider 2026.3.1 (`RD-263.8311.205`), use 0.3.25.

This release updates both Rider compatibility bounds and pins the new SDK's `rider-model.jar` by size and SHA-256. Regenerating the protocol produced identical Kotlin and C# sources. The ten tools keep their existing contracts and implementation. Plugin Verifier 1.411 reported **Compatible**.

An independent rebuild of the 55-file source snapshot reproduced the 405,498-byte plugin ZIP tested in Rider. All 27 scheduled tasks ran offline using existing dependency caches. All six isolated checks passed, including 57 SDK downloader cases.

After indexing, the seven read-only Lyra checks and a follow-up inspection returned `ok` at the current source positions. Rider found 13 references to `ULyraExperienceManagerComponent::IsExperienceLoaded`, 37 entries in the component header and two direct base types. The diagnostics sample produced the same four warnings. The upstream `UActorComponent::EndPlay` summary matched direct inspection this time. Earlier runs showed intermittent differences, so use `resharper_cpp_inspect_symbol` at the returned location to confirm the signature and definition when needed. [Validation record](docs/VALIDATION.md)

## 0.3.25

Use **0.3.25** with **Rider 2026.3.1 on Windows, build `RD-263.8311.205`**. Use 0.3.24 for Rider 2026.3.0.2 (`RD-263.7307.355`).

The build and plugin descriptor now require the new Rider build. The SDK lock pins the updated `rider-model.jar` by size and SHA-256. The ten C++ tools compiled against the new host, and regenerating the protocol produced the same Kotlin and C# sources. Plugin Verifier 1.411 reported **Compatible**.

An independent build of the 55-file source snapshot reproduced the 405,498-byte plugin ZIP tested in Rider. All 27 scheduled tasks executed offline using existing dependency caches, and all six isolated checks passed, including 57 SDK downloader cases.

After Rider finished indexing the Unreal Engine sources, all eight Lyra calls returned `ok`. Seven complete responses matched 0.3.24. The diagnostics tool returned the same four warnings, with one additional raw highlight below the warning threshold. The upstream query again identified `UActorComponent::EndPlay` correctly. To obtain the canonical signature and implementation location, use `resharper_cpp_inspect_symbol` at the position the upstream query returns. [Validation record](docs/VALIDATION.md)

## 0.3.24

Use version **0.3.24** with **Rider 2026.3.0.2 on Windows, build `RD-263.7307.355`**. Use 0.3.23 for Rider 2026.3.0.1 (`RD-263.7307.325`).

The plugin pins both compatibility bounds to the new build. The model extracted from the matching Rider SDK has the same size and SHA-256 as the 0.3.23 input. The ten existing tools compiled against the new host. Plugin Verifier 1.411 reported **Compatible**.

The 55-file public source snapshot reproduced the 405,501-byte plugin ZIP used for the installed regression. All 27 build and validation tasks ran offline with existing dependency caches. All six isolated checks passed, including 57 SDK downloader cases.

Seven read-only scenarios and one follow-up inspection on an indexed Lyra project returned exactly the same responses as 0.3.23. Six scenarios met all expectations. The override query found the correct direct base method, `UActorComponent::EndPlay`, but its summary again differed from direct inspection in signature, navigation and declaration count. Use `resharper_cpp_inspect_symbol` at the returned position for those details. The lightweight backend also repeated its two startup errors about a missing C++ service. The main backend handled all eight calls. [Validation record](docs/VALIDATION.md)

## 0.3.23

Version 0.3.23 targets **Windows / Rider 2026.3.0.1 `RD-263.7307.325`**. Use 0.3.22 for the previous Rider build `RD-263.7307.258`.

- Updates both Rider build bounds and locks the matching SDK's `rider-model.jar` by size and SHA-256.
- Regenerating the protocol with the new model produced the same Kotlin and C# sources. The ten tools retain their existing contracts and semantic implementation.
- RD generation, C# and Kotlin compilation, packaging, configuration validation and five isolated plugin checks passed. JetBrains Plugin Verifier 1.411 reported **Compatible** for the target build.

The 55-file source snapshot independently rebuilt the same 405,497-byte plugin ZIP that was tested in Rider. All 27 build and validation tasks ran offline using existing dependency caches and the locked model. The six isolated checks passed, including 57 loopback downloader cases.

Rider loaded the verified package, and Codex discovered all ten tools. Six of seven representative read-only scenarios met their expectations. The seventh returned the correct direct upstream `UActorComponent::EndPlay`, but its signature, navigation and declaration count differed from an additional inspection at the returned position. All eight calls reported `ok` with empty query diagnostics. Inspect the upstream member when those details matter.

At startup, Rider's lightweight backend twice reported a missing C++ service while constructing the plugin component. The same error was recorded with 0.3.22. The main backend served the semantic queries. [Validation record](docs/VALIDATION.md)

## 0.3.22

This compatibility update targets **Windows / Rider 2026.3 `RD-263.7307.258`**. Both Rider build bounds are pinned to this exact target; earlier Rider builds require their matching earlier plugin package.

- Updates the exact Rider build restriction and matching RD model input and integrity lock.
- Adds focused single-disk ZIP64 V1 support to the SDK extraction helper, including 64-bit directory offsets and entry extended fields. Bounded Range reads, source-bound caches, expected size/SHA-256 checks and verified output replacement remain in place; complete SDK downloads, split archives and ZIP64 V2 are not supported.
- Expands the loopback-only downloader checks from 36 to 57 cases, including sparse archives with offsets above 4 GiB and malformed-metadata rejection.
- Retains the 0.3.17 semantic implementation, ten tool contracts, generated protocol sources, and build-tool versions. No plugin API adaptation was required.

RD generation, C#/Kotlin compilation, packaging, configuration validation, five isolated plugin regression harnesses, the 57 downloader cases, and Plugin Verifier 1.411 **Compatible** passed during the upgrade. Installed DLL/JAR hashes and the loaded version matched the verified package. Seven read-only calls passed the representative search, inspection, reference, outline, direct-base, upstream-override and diagnostic checks.

The 55-file public source snapshot was independently rebuilt with all 27 scheduled tasks and six isolated harnesses passing, including 57 downloader cases. Its plugin ZIP was byte-for-byte identical to the installed package. This source build reused existing dependency caches, the verified model and Python 3.12.11; it was not an empty-cache first build or another live semantic regression. Only documentation was updated afterward, without another binary rebuild.

EndPlay returned the canonical summary in this run; this does not establish that the state-dependent summary limitation is fixed. Conversion-query completeness and some external-source position mappings also remain known limits. Generic Rider thread-pool and short RD watchdog warnings were observed without an established cause. See the [validation record](docs/VALIDATION.md) for the evidence and unperformed checks.

## 0.3.21

This compatibility update targets **Windows / Rider 2026.2.4.1 `RD-262.11879.119`**. Both Rider build bounds are pinned to this exact target; earlier Rider builds require their matching earlier plugin package.

- Updates the exact Rider build restriction and the matching SDK distribution URI in the RD model lock. The model content, size and SHA-256 are unchanged from 0.3.20.
- Retains the 0.3.17 semantic implementation, ten tool contracts, generated protocol sources, and build-tool versions.
- Updates the build requirements and validation record for the new target.

RD generation, C#/Kotlin compilation, packaging, configuration validation, five isolated plugin regression harnesses, and Plugin Verifier 1.411 **Compatible** passed during the upgrade. Installed DLL/JAR hashes and the loaded version matched the verified package. Eight read-only calls covered seven representative scenarios plus an EndPlay inspection comparison: search, ordinary inspection, references, outline, direct base types and diagnostics behaved as expected.

The 55-file public source snapshot was independently rebuilt with all 27 scheduled tasks and six isolated harnesses passing, including 36 downloader cases. Its plugin ZIP was byte-for-byte identical to the installed package. This source build reused existing dependency caches and the verified model.

The upstream EndPlay relationship was correct, while its signature, navigation and declaration count differed from direct inspection, reproducing the previously documented summary limitation. This issue remains unresolved. Conversion-query completeness and some external-source position mappings also remain known limits. See the [validation record](docs/VALIDATION.md) for the evidence and unperformed checks.

## 0.3.20

This compatibility update targets **Windows / Rider 2026.2.3.1 `RD-262.10968.170`**. Both the minimum and maximum Rider build are pinned to that exact target; earlier Rider builds require the corresponding earlier plugin package.

- Updates the Rider build restriction and the matching RD model input and integrity lock.
- Retains the 0.3.17 semantic implementation, ten tool contracts, generated protocol sources, and build-tool versions.

RD generation, C#/Kotlin compilation, packaging, configuration validation, five isolated plugin regression harnesses, and Plugin Verifier passed against the new target during the compatibility upgrade. Installed DLL/JAR hashes and loaded version were confirmed; a direct MCP handshake and tool listing returned all ten custom tools.

C++ semantic queries were not rerun on this Rider build. This release's preparation reuses that verified binary and does not include an independent rebuild of the exported source snapshot. Earlier semantic observations remain tied to their recorded plugin and Rider versions. Conversion-query completeness, external-source position mapping, and state-dependent upstream `EndPlay` summaries remain known limits. See the [validation record](docs/VALIDATION.md) for scope and evidence.

## 0.3.17

This release incorporates the changes since the public `0.3.10` release. The target remains **Windows / Rider 2026.2.2 `RD-262.10315.191`**, with the same ten tools and response schemas.

- Corrects exact-name lookup for indexed template specializations, including qualified template arguments, and for conversion and literal operators. Candidate index keys are separated from exact-name matching. Ordinary short-name searches, template-family lookup, case sensitivity, qualified-name filtering, and pagination remain available.
- Supports both C++ operator spellings and Rider's returned conversion/literal name forms. Unsupported syntax is reported explicitly; unexpected SDK failures preserve their preparation stage and cause as tool errors. Parsing uses an in-memory C++ context and creates no project file.
- Corrects symbol-kind classification for global, member, conversion and literal operators, and concepts, including `kinds` filtering.
- Preserves case-distinct C++ entities in hierarchy deduplication and direct/indirect relationship classification.
- Restricts upstream override queries to virtual override relationships, excluding non-virtual name hiding. Missing or incomplete relationship models remain `partial`; known relationships, source mapping, and pagination are retained.
- Checks existing-file registration containment using resolved physical paths, closing the intermediate-directory-alias escape. Ordinary registration faults retain the known execution stage and same-argument retry guidance; cancellation continues to propagate.
- Attributes timeout messages only to the tool's own timeout scope and preserves caller cancellation. Stabilizes two logging-failure tests without changing the best-effort logging policy.
- Clarifies diagnostics position filtering: caret matching includes the end position, while returned character ranges remain end-exclusive.
- Hardens the source-build downloader with bounded HTTP Range reads, attempt deadlines, case-sensitive ZIP entry matching, source-bound cache validation, required expected size/SHA-256, and verified output replacement. `rider-model.lock.json` also enforces the model's size and hash before RD classpath use. These source-build utilities do not change the installed plugin's runtime dependencies.

Installed acceptance covered exact template and operator queries, ordinary-name and negative controls, pagination, and inspection of returned targets. The changes also received focused hierarchy, path-containment, cancellation and error-recovery checks during development. Isolated tests and representative runtime results are described separately in the [validation record](docs/VALIDATION.md).

Known limits remain. Conversion searches can return the correct target with `partial` results when other index occurrences cannot be resolved. Some external sources have primary C++ PSI but are unavailable through the position-query route. Upstream `EndPlay` metadata can differ from inspection. This release does not claim to fix those gaps or to cover every C++/Unreal state; see the [tool reference](docs/TOOLS.md).

## 0.3.10

This release incorporates the changes since the public `0.3.7` release.

- Updates the target to **Windows / Rider 2026.2.2 `RD-262.10315.191`**, with matching minimum and maximum build restrictions. Earlier Rider builds require the corresponding earlier plugin package.
- Corrects search identities recovered from index entries with a null or missing linkage entity. A parser occurrence supplies only a physical identifier position; the existing position resolver must establish one valid, non-null canonical linkage entity before the result is returned.
- Uses that resolved entity for the qualified name, kind, metadata, exact-name filtering, and deduplication. Parser lexical nesting is no longer exposed as a symbol identity or used to match a qualified query.
- Reports `unresolved_indexed_symbols` when a recovery candidate cannot resolve to one canonical entity. These entries increase `page.skipped_count`, keep the response `partial`, and leave `page.total_mapped_count` unknown. Ambiguous candidates are not selected arbitrarily.
- Recovers source symbols for upward override members with no attached parser symbols through Rider's resolve-to-linkage semantic identity and global symbol index. The existing physical source mapping remains in use, with no name or text-search fallback.
- Uses the matching Rider RD model and bundled JBR 25.0.4. Build-tool versions, the ten tool contracts, generated protocol sources, response schema, timeout and threading behavior, and optional unsuccessful-call logging remain unchanged. Temporary semantic sampling code is absent.

Installed checks covered 20 selected calls: recovered search identities, filtering, paging and navigation agreed, false nested qualified names no longer matched, and upstream recovery remained correct. See the [tool reference](docs/TOOLS.md) and [validation record](docs/VALIDATION.md) for scope and limits.

## 0.3.7

- Fixes a null-reference failure in C++ symbol inspection when Rider's index returns an unresolved mapping.
- Corrects file outlines that reported qualifier-group nodes as missing declarations. Members inside those groups remain in the outline; the grouping nodes do not increase `skipped_count` or cause a false `partial` response.
- Keeps query diagnostics concise. Unreal asset references omitted from source results are summarized by count in one sentence, while the response remains `partial`. Other recovery and incompleteness messages are shortened without removing their meaning.
- Corrects hierarchy-result completeness: recognized Unreal asset results remain outside the C++ hierarchy scope, while unavailable C++ results and unsupported shapes are reported as incomplete. Derived/overriding relationships that cannot be confirmed after an incomplete direct query are marked `unknown`.
- Adds isolated regression checks for omission messages, hierarchy-result classification, relation certainty, and qualifier-group child traversal. Installed checks cover all ten tools through 13 selected calls; they do not repeat the full historical semantic or stress matrices.

The ten tools, input parameters, RD model, and exact **Windows / Rider 2026.2.1 `RD-262.9437.287`** target remain unchanged. Optional unsuccessful-call logging remains disabled by default. See the [tool reference](docs/TOOLS.md) and [validation record](docs/VALIDATION.md) for details and coverage.

## 0.3.6

- Adds optional local JSONL logging for non-`ok` responses and tool errors observed by the Kotlin frontend, including timeouts and final cancellations. Ordinary successful calls are not logged. Records support later review; an unsuccessful call is not automatically a plugin defect.
- Adds **Record unsuccessful MCP calls** under **Settings > Advanced Settings > ReSharper MCP Toolset**, disabled by default.
- Stores logs in Rider's log directory with a 32-record queue, a 256 KiB record limit, 8 MiB file rotation, and a 128 MiB retention target. Background writing is best effort: log loss is permitted, and tool execution does not wait for disk writes. Active log files remain readable on Windows while Rider is running.
- Keeps the ten tool contracts, C# query implementation, RD protocol, and exact Rider target unchanged. Exceptions absorbed inside the backend are not collected by this frontend log.
- Adds detached logging checks, including active-file reading and retention protection across separate JVM processes. Installed runtime checks cover logging boundaries, live settings toggles, and a timeout followed by a successful query; they do not repeat the full historical C++ semantic matrix.

See the [logging description](README.md#unsuccessful-call-logs) and [validation record](docs/VALIDATION.md) for scope and evidence.

## 0.3.4

ReSharper MCP Toolset brings ReSharper C++ intelligence to AI assistants through Rider's built-in MCP server. Its workflows are designed around Unreal Engine C++ development, from game and GameFeature modules to Rider-known Engine source.

### Included capabilities

- Ten tools covering symbol inspection, exact symbol search, references, type and override relationships, file outlines, C++ diagnostics, and explicit existing-file registration.
- ReSharper C++ semantic queries across the current solution and Engine/library source known to Rider, with physical locations, ambiguity handling, pagination, and explicit partial results.
- A focus on UE C++ scenarios, including game and GameFeature modules, Engine symbols, templates, and reflection macros.
- Nine tools that do not edit source contents, plus one explicit project-model registration action for an existing regular C++ file.

The tool set builds on the 0.3.3 semantic baseline. See the [tool reference](docs/TOOLS.md) for the contracts and how to combine the tools.

### Target environment

Windows with Rider 2026.2.1, build `RD-262.9437.287`, its C++ support, and its built-in MCP server. Codex is the client used for the recorded runtime validation. See [validation](docs/VALIDATION.md) for the distinction between current and historical evidence.

### Licensing and installation

The project uses GPL-3.0-only with a limited Rider/ReSharper host linking permission. Read [LICENSING.md](LICENSING.md) for the license scope and [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) for dependency roles and acknowledgments.

Install the plugin ZIP through Rider's **Install Plugin from Disk** action. Keep the plugin archive, corresponding source version, and download checksum together. The [README](README.md#install-and-connect) covers installation and MCP setup; the [build instructions](docs/BUILDING.md) cover building from source.

### Known limits

The target Rider build is deliberately narrow. Large Engine queries can be expensive, diagnostic pagination reruns analysis, and unmappable semantic results are reported as partial. The plugin does not provide builds, debugging, refactoring, Quick Fixes, a standalone call graph, or running Unreal Editor control. See the [README](README.md#behavior-and-limits) and [tool reference](docs/TOOLS.md).
