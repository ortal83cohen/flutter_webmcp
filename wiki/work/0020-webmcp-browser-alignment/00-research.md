# Research: Align native publication with current WebMCP browsers

## Question

Which WebMCP changes after the local Chrome 152 baseline affect native tool publication in `webmcp_flutter` 0.1.12?

## Answer

Retain the imperative `document.modelContext` publisher. Correct the registration options, handle the browser activity event transition, add an opt-in output schema, and signal asynchronously queued publication work to browsers that support readiness. Chrome 160's new discovery handle matters for browser verification. [Local baseline](../../product/webmcp-contract.md#browser-boundary) · [Chrome API updates](https://developer.chrome.com/docs/ai/webmcp/updates)

## Findings

### Registration and events

The current package puts `exposedTo` on the definition. Chrome and the draft put it in registration options next to the lifetime signal. Chrome 156 moved activity events to the model context. Feature detection can support both event targets. Package-specific baseline results and launch conditions are recorded separately. [Registration research](research/registration.md) · [Browser baseline](research/browser-baseline.md) · [Chrome imperative API](https://developer.chrome.com/docs/ai/webmcp/imperative-api)

### Structured output

Chrome 159 supports author-supplied output schemas. The current callback returns pre-encoded text. Returning a normalized JavaScript value for opted-in tools aligns the callback with the schema. Chromium and the draft currently differ on serializing some primitive callback values. [Output research](research/output.md) · [Serialization issue](https://github.com/webmachinelearning/webmcp/issues/361)

### Readiness and discovery

Chrome 160 supports readiness promises and introduces `Tool` interface instances for discovery. The publisher already owns a serial browser mutation queue. In-page discovery and execution can verify publication and cleanup. Readiness is an advisory signal for browser-agent observation, with initial Flutter bootstrap timing unresolved. [Readiness research](research/readiness.md) · [Chrome 160 updates](https://developer.chrome.com/docs/ai/webmcp/updates#chrome_160)

## Options considered

| Option | Cost | Decision |
| --- | --- | --- |
| Scope changes to native publication with optional Dart metadata | Existing callers retain the local registry and schema-less callback contract | Proceed. The registration probe identifies a concrete gap, and optional APIs allow older engines to continue. |
| Convert every native result to a JavaScript value | Alters existing string output on Chromium | Reserve typed callback values for tools with explicit output schemas. |
| Provide a Dart consumer API, a declarative HTML integration, or a startup bootstrap contract | Expands the package beyond publisher interop and depends on draft behavior | Defer. |

## Constraints discovered

- Browser-native support remains experimental. The authoritative design reference is the 10 December Community Group draft, and the Chrome updates describe implementation milestones. [WebMCP draft](https://webmachinelearning.github.io/webmcp/) · [Chrome experimental support](https://developer.chrome.com/docs/ai/webmcp#get_started)
- Explicit origin exposure depends on a delegated iframe permissions policy, producer opt-in, and consumer discovery opt-in. The browser remains the origin trust authority. [Registration research](research/registration.md)
- The schema feature does not establish a validation or primitive-serialization guarantee. Existing JSON safety limits and sanitized errors are part of the publisher contract. [Output research](research/output.md)
- Local Chrome 158, cached Chrome for Testing 159.0.8154.6, and the official Chrome for Testing 160.0.8195.19 headless shell are available for direct conformance checks. The Chrome 160 binary reported `Google Chrome for Testing 160.0.8195.19`. [Official Chrome for Testing builds](https://googlechromelabs.github.io/chrome-for-testing/)

## Unresolved

- [UNRESOLVED: Confirm the updated Flutter package behavior against real browsers, including registration options, output schema discovery, and readiness hook wiring.]
- [UNRESOLVED: Establish how a production browser agent observes initial tools during Flutter bootstrap. The browser observation cutoff and authenticated agent trace are outside this work item.]
- [UNRESOLVED: Chromium result serialization and browser-side output validation may change as upstream issues #361 and #92 are resolved.]

## Sources

- [Registration stream](research/registration.md), [output stream](research/output.md), and [readiness stream](research/readiness.md), inspected 11 December 2026.
- [Chrome API updates](https://developer.chrome.com/docs/ai/webmcp/updates) and [WebMCP Community Group draft](https://webmachinelearning.github.io/webmcp/), updated 10 December 2026, consulted 11 December 2026.
