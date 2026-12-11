---
id: adr-0007-webmcp-browser-alignment
title: "ADR 0007: Opt into native callback values and detect readiness support"
status: active
owner: unassigned
last_verified: 2026-12-11
applies_to: ["lib/src/webmcp_tool.dart", "lib/src/transport/**"]
summary: An explicit output schema opts into native JSON callback values, and an optional browser hook receives finite publication promises.
---

# ADR 0007: Opt into native callback values and detect readiness support

- Status: accepted
- Date: 2026-12-11
- Deciders: work item 0020 maintainers

## Context and problem statement

How should the publisher adopt browser output schemas and publication readiness
while preserving existing callback behavior and third-party native boundaries?

## Decision drivers

1. Keep schema-less callbacks compatible with existing text consumers.
2. Deliver native JSON values for authored schemas within the existing safety limits.
3. Keep readiness optional and bounded to the queued work it announces.

## Considered options

1. Keep all callback results as encoded text and leave readiness to application startup.
2. Return native values for all callbacks and require readiness on the native boundary.
3. Opt into native values with an output schema and detect readiness at the browser seam.

## Decision outcome

An authored `outputSchema`, including an empty map, selects native JSON
callback values after the publisher has checked and encoded the result.
Schema-less callbacks continue to resolve to encoded JSON text. A callable
`waitForToolsUntil` receives a promise for the captured publication queue
tail. The tail covers the initial nonempty snapshot or an observed mutation.
The internal capability preserves the required boundary interface.

## Consequences

- Existing callback consumers keep their text contract. Authors can add
  typed metadata and include safe errors in the declared result shapes.
- Consumers must handle the tested browser's primitive result text conventions.
- The publisher can signal queued work after Flutter starts. Browser
  discovery deadlines and model selection remain browser responsibilities.

## Confirmation

`flutter test --platform chrome test/transport_web_browser_test.dart` checks
exact callback values, preserved encoded text, and callable readiness with
graceful degradation. `flutter test test/native_publisher_test.dart` checks
queue settlement, registration failure, and independence from pending calls
and later blocked mutations.

## Pros and cons of the options

- Keeping text everywhere preserves existing consumers with one callback
  format. It leaves browser schemas without native values and provides no
  readiness signal for Flutter publication.
- Returning native values everywhere simplifies the callback format and makes
  readiness explicit at the boundary. It changes existing text behavior and
  requires custom boundaries to implement a new method.
- Opting in and detecting support preserves both interfaces and lets capable
  browsers receive the new behavior. The publisher must maintain both
  callback formats.

## More information

- [Browser alignment plan](../work/0020-webmcp-browser-alignment/01-plan.md)
- [Browser alignment verification](../work/0020-webmcp-browser-alignment/04-verification.md)
- [WebMCP product contract](../product/webmcp-contract.md)
