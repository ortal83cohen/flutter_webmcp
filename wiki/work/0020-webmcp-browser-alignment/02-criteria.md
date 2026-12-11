# Acceptance criteria: Align native publication with current WebMCP browsers

## Frozen

- Frozen at: 2026-12-11
- Frozen by: root

## Criteria

| ID | Criterion | How it is checked | Negative case |
|---|---|---|---|
| AC-001 | When publishing, the browser receives the supplied origin list in options beside a working lifetime signal. Omission, empty and populated lists remain distinct. The flat helper retains its existing origin metadata. | Inspect both native arguments for all three inputs, inspect the helper and abort an owned registration. | No definition carries exposedTo and default options have no exposure member. |
| AC-002 | When a context exists, each activity kind selects its advertised modern event target or falls back to window independently and delivers one observation with its tool name. | Dispatch activation and cancellation on both targets with modern, legacy and split capabilities. Repeat after reattach. | Wrong targets, malformed names and events after unsubscribe produce no observations. No context produces no subscription. Activity cancellation alone does not abort execution. |
| AC-003 | When an author supplies an output schema to a manual or decoded tool, a plain or decoded action, or a programmatic tool wrapped by a page, the resulting descriptor retains the authored schema. | Exercise each construction path, mutate the original outer map, and attempt an outer mutation on the tool. | Caller mutation does not alter descriptor keys, the descriptor rejects mutation and omission yields null. |
| AC-004 | When registering a schema-aware tool, the native definition exposes the complete authored schema, including an explicit empty schema. | Capture the native definition for omitted, empty and nonempty schemas and compare JSON structure. | Omitted schema has no native property and no authored schema is augmented with an inferred error branch. |
| AC-005 | When a schema-aware callback resolves, its native JavaScript value represents the sanitized JSON result, including structured errors and boundary fallback. | Invoke captured callbacks for object, list, ordinary, empty and numeric-looking strings, number, boolean and null. Exercise handler failure and adapter fallback. | Failures expose allowlisted error fields without private exception text. Schema-less callbacks still return their previous encoded text, including quoted strings and encoded failures. |
| AC-006 | When publication work is queued for initial snapshot or live additions and removals, supported boundaries receive finite readiness promises covering that work in existing queue order. | Gate registrations, capture signals on attach and live changes, observe settlement after publication or removal, and reject a registration. | Earlier signals settle independently of later blocked mutations and pending executions. Failed registration releases its signal and later work runs. |
| AC-007 | When the JS readiness hook exists, the adapter invokes it on its model context. Existing boundaries implementing only WebMcpNativeBoundary remain usable. | Assert JS receiver and promise, run existing boundary implementations, test absent and noncallable hooks. | A synchronous browser exception during readiness cannot prevent publication or cleanup. |
| AC-008 | When checking experimental browser support, evidence identifies browser version, enabled features, fixture and whether it exercised Flutter publication or the direct API. | Exercise package publication and inspect registration/discovery in a delegated cross-origin Chrome 158 setup, output schema and structured execution on 159.0.8154.6, and current handles and readiness wiring on 160.0.8195.19. Invoke the original handles and record observable output. | Omitted and empty exposure siblings stay undiscoverable cross-origin. Record absence after cleanup and distinguish eventual discovery from agent readiness. |

## Non-functional criteria

| ID | Criterion | How it is checked | Negative case |
|---|---|---|---|
| AC-009 | When opting in to structured output, the same native size, depth and safety checks apply before conversion. Local dispatch and the lower-level text handler retain their interfaces and behavior. | Exercise bounded and oversized or unsupported outputs, local dispatch and existing publisher tests. Run bash tools/check.sh and flutter test --platform chrome test/transport_web_browser_test.dart and record output. | Oversized and unsafe outputs yield sanitized invalidOutput errors through the schema-aware adapter. |
| AC-010 | When a developer reads the public contract, it describes origin delegation and defaults, shallow schema ownership, complete result variants, consumer validation, Chromium primitive text behavior and the scope of readiness. | Inspect the updated product and user-facing documentation against the tested API and observed browser versions. | Documentation promises neither universal one-parse string compatibility nor discovery before Flutter bootstrap. |

## Explicitly not required

Annotation generation, a Dart discovery client, declarative forms, universal browser enforcement, and authenticated agent traces are outside this work item.

## Verdict log

| Round | Date | Verdict | Report |
|---|---|---|---|
