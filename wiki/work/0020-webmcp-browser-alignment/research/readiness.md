# Native publisher readiness and discovery harnesses

## Question

How should the native publisher signal tool readiness for startup and live Flutter registry changes, and how should browser conformance helpers handle Chrome 160 tool handles?

## Answer

Feature-detect the browser readiness method and signal the startup snapshot plus live publication work when the publisher can observe it. Bound each readiness promise to a finite batch of queued browser registration and removal operations. First-document discovery can precede Flutter startup, and route semantics can arrive in later frames, so publisher readiness covers the work already scheduled, with later changes signaling their own readiness. Browser harnesses can continue reading selected attributes and invoking the original discovered tool handle, using the current object-based invocation input for current Chrome.

## Findings

### Browser readiness is an optional agent signal

- **Claim.** Chrome introduced `document.modelContext.waitForToolsUntil(promise)` in 160.0.8185.0. The draft releases each call on fulfillment, rejection, or an implementation-defined timeout. Chrome documents a 10-second limit. WebIDL allows synchronous errors for inactive documents and forbidden permissions-policy use.
- **Evidence.** Chrome documents repeated calls and illustrates a same-document route swap using abort plus an all-settled registration batch. The draft defines a pending count, a release path for both promise outcomes, and a per-call timeout.
- **Sources.** [Chrome API updates](https://developer.chrome.com/docs/ai/webmcp/updates), [Chrome Imperative API](https://developer.chrome.com/docs/ai/webmcp/imperative-api), [WebMCP Community Group draft, ModelContext](https://webmachinelearning.github.io/webmcp/#modelcontext-interface).

### The publisher has an existing batch boundary

- **Claim.** The current queue provides a finite unit of publication work. The native boundary should attempt the call only when the method is callable, retain `document.modelContext` as its receiver, and isolate synchronous failures from publication. Readiness is an advisory signal, so success and failure of the queue both release the hold.
- **Evidence.** Attach subscribes to registry changes, enqueues the snapshot, and awaits the captured queue tail. Later registry observer notifications append additions or removals synchronously. An addition awaits browser registration, aborts stale ownership, and records native failures. A removal aborts the owned registration on the same queue. Handler execution follows a separate callback and promise. Detach unsubscribes then drains the queue and aborts owned registrations. The browser boundary already feature-detects `registerTool` and uses an individual lifetime controller. An implementation can announce the startup snapshot once and open a live hold synchronously on the first observed mutation in a burst, with the hold wired to the captured last queue tail for that burst. New mutations after sealing a batch can open a later hold.
- **Sources.** `lib/src/transport/webmcp_native_publisher.dart:175–231,278–324,331–365,534–553`, `lib/src/webmcp.dart:143–193,275–295`, `lib/src/transport/native_publisher_boundary_web.dart:30–83`, [Chrome Modern Web Guidance](https://developer.chrome.com/docs/modern-web-guidance/guides/webmcp/agentic-javascript-tools).

### Flutter startup and route lifecycle limit the signal

- **Claim.** Startup attach covers the initial synchronous registry snapshot. Route tools register later, after eligible semantic capture, and then use the same live publication path. The current async Flutter bootstrap gives no proof the call reaches the browser before its first discovery cutoff.
- **Evidence.** The example starts from a body-level async bootstrap. Dart `main` awaits runtime installation and only then calls `runApp`. Installation registers global sources and the session before attaching the native publisher. Page capture is scheduled via a post-frame callback. Successful capture adds page and source tools to scopes. Disposal closes the scopes and removes their tools, while eligibility revocation invalidates access without closing the scopes. Consequently a readiness signal can bracket additions or removals already visible in the registry, with any gap across frames or before Dart starts outside that bound.
- **Sources.** `example/web/index.html:3–13`, `example/lib/main.dart:9–14`, `example/lib/example_runtime.dart:56–82`, `lib/src/page/webmcp_page.dart:149–165,179–191,235–259,295–323,569–615`, `lib/src/webmcp_scope.dart:63–73`, [initial discovery discussion](https://github.com/webmachinelearning/webmcp/issues/328).

### Chrome 160 changes discovered handles, while browser-agent observation is a separate mechanism

- **Claim.** From Chrome 160.0.8173.0, `getTools()` returns `Tool` interface instances. Use explicit named attributes for reporting, use `source` with `window` fallback if reporting the registering window, normalize absent schema and annotation values, and pass the original in-page handle back to `executeTool()`. A stale handle has its old internal identity and can reject with `NotFoundError` after unregistering or replacing a tool.
- **Evidence.** The interface exposes attributes through IDL, and spreading or stringifying a whole handle has no useful metadata. The browser cannot structured-clone the handle. Both native spike harnesses already find by `name` and pass the discovered object directly, which preserves identity. Both pass stringified input from their earlier baseline, even though Chrome switched the documented invocation input to an object in version 155. The raw fixture already reads specific attributes and accommodates older string schemas. The final package runner polls for discovery before invoking, so it can observe eventual publication. The 10 December draft describes a separate observation mechanism for browser agents, carrying the document readiness flag. The in-page `getTools()` algorithm enumerates tools without an explicit wait for that flag. Use a package test to prove the readiness promise lifecycle and use a real browser harness to prove discovery and execution. An in-page polling loop alone provides evidence of eventual tool presence.
- **Sources.** [Chrome API updates](https://developer.chrome.com/docs/ai/webmcp/updates), [WebMCP Community Group draft, ModelContext](https://webmachinelearning.github.io/webmcp/#modelcontext-interface), [WebMCP Community Group draft, page observations](https://webmachinelearning.github.io/webmcp/#page-observations), `spikes/native-publisher/web/webmcp_fixture.js:289–298,360–398,505–516`, `spikes/native-publisher/tool/run_final_package_conformance.py:116–167`, `test/transport_web_browser_test.dart:100–136`.

## Options considered

| Option | How it works | Trade-off | Assessment |
|---|---|---|---|
| Startup snapshot and bounded live batches | Signal at attach and on observed add/remove bursts, then settle on the corresponding queue tail | Covers package-owned browser work with an internal boundary hook | Preferred |
| One hold per mutation | Link every observed change to its queue tail | Simple mapping with repeated calls during registry bursts | Viable fallback |
| Startup snapshot only | Signal the queue captured by attach | Later registrations and removals are outside the signal | Incomplete for routes |
| Early host head script with an explicit handoff | Open an initial hold while parsing the head and release after a declared host milestone | Can reach either proposed cutoff, but needs host bootstrap and completion wiring | Outside publisher scope |

## Constraints

- Limit readiness to publication work, excluding tool execution, semantic action results, and app idle. Keep the wiring internal to the existing registry and publisher lifecycle. See `lib/src/transport/webmcp_native_publisher.dart:175–231,278–365`.
- Model absence, missing methods, and synchronous browser exceptions as optional readiness behavior. Preserve publication and local registry behavior. See [Chrome Modern Web Guidance](https://developer.chrome.com/docs/modern-web-guidance/guides/webmcp/agentic-javascript-tools) and the [draft ModelContext algorithm](https://webmachinelearning.github.io/webmcp/#modelcontext-interface).
- Keep route admission and browser readiness separate. Readiness follows published sets, and a mounted route can remain published while admission rejects calls. See `lib/src/page/webmcp_page.dart:179–191,569–615`.

## Unresolved

- [UNRESOLVED: Which document lifecycle cutoff ultimately governs the first browser-agent observation? Chrome lists end of head parsing and DOMContentLoaded, and the draft links the open issue.]
- [UNRESOLVED: Which installed browser build and agent or testing surface can supply direct evidence that a browser-agent discovery observation honors a readiness hold? This stream inspected sources and harnesses without running a browser.]
- [UNRESOLVED: Does the target Chrome 160 build still accept legacy string input in the historical spike harnesses? The documented signature is object-based, and the legacy fallback is version-specific.]

## Sources

- [Chrome for Developers, WebMCP API updates](https://developer.chrome.com/docs/ai/webmcp/updates), published 2026-11-26, consulted 2026-12-11.
- [Chrome for Developers, Imperative API](https://developer.chrome.com/docs/ai/webmcp/imperative-api) and [Modern Web Guidance](https://developer.chrome.com/docs/modern-web-guidance/guides/webmcp/agentic-javascript-tools), consulted 2026-12-11.
- [Web Machine Learning Community Group, WebMCP draft](https://webmachinelearning.github.io/webmcp/), dated 2026-12-10, and [issue #328](https://github.com/webmachinelearning/webmcp/issues/328), consulted 2026-12-11.
- Repository source and harness paths cited above, inspected 2026-12-11.
