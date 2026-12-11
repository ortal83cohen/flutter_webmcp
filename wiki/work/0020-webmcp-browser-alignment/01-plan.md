# Plan: Align native publication with current WebMCP browsers

## Goal

Flutter applications can publish explicitly shared tools and typed results to supporting browsers. The publisher can tell the browser when a finite set of registry mutations has reached native registration or removal.

## Approach

In native_publisher_boundary_web.dart, build the browser arguments from the descriptor. Keep the public flat metadata helper compatible with consumers. Move the optional origin list from the actual browser definition to the registration options alongside its lifetime signal. For each activity event, use the corresponding advertised handler on the model context when it is an event target, otherwise use the legacy window target when a context exists. Remember the target and listener for each subscription. Keep activity observation independent of invocation and its abort signal.

Give WebMcpTool and its decoded factory an optional outputSchema with the same shallow snapshot semantics as inputSchema. Forward it through both WebMcpAction construction paths and WebMcpPage domain tool wrapping. Include explicit empty schemas. For an opted-in browser callback, convert the publisher's already normalized and encoded JSON to a native JavaScript value. Apply this conversion to resolved errors and the adapter's safe input-error fallback. The authored schema describes all expected resolved values, including wrapped receipts and errors when applicable.

Add a capability interface in a non-exported transport source so existing native boundaries retain their signatures. The browser implementation detects a callable waitForToolsUntil on the current model context and invokes it with that receiver. Ignore missing support and isolate synchronous exceptions. On attach, announce the finite queue tail for an initial nonempty snapshot. On subsequent additions or removals, announce a finite captured tail before the queued work runs. A signal may cover one mutation. Release on completion or failure, retain serial ordering and leave the browser's own deadline in effect. Invocation futures never participate.

## Why this approach

The [research](00-research.md) found that Chromium discovers explicitly shared tools through the options argument. Binding on both targets would allow duplicate activity. Changing every result to a native value would change existing text behavior. A capability on the required boundary would impose a new method on third-party implementations. Waiting for the registry to stop changing would let live mutations prolong an earlier hold indefinitely.

## Steps

1. Correct native registration and event binding in the browser boundary. Exercise actual argument positions, feature combinations, cleanup and cancellation.
2. Add and propagate output descriptors in runtime tools and widgets. Check callbacks at the browser seam and preserve local invocation, wire limits and the lower-level text handler.
3. Connect the optional readiness hook to initial and live publication work. Test settlement, ordering and graceful degradation with a pending registration and a separately pending execution.
4. Run package checks and exercise the available browsers. Prepare the user-facing and product contract documentation with the observed behaviors and limitations before the blind implementation review. Complete the documentation phase by checking the verified contract, links and decision record.

## Interfaces and shared decisions

Origin authorization remains the browser's responsibility. The default omits exposure and an explicit empty list stays empty. New author metadata is optional and its outer map is immutable. Consumers own validation. Existing callbacks without schemas keep returning encoded text. The public native invocation handler still returns a future of text. The three implementation groups work in sequence, handing off the browser adapter and its tests only after each group's focused checks.

## Risks

| Risk | Likelihood | Impact | Mitigation | Trigger |
|---|---|---|---|---|
| Exposure becomes broader than requested | Possible | Other origins discover tools | Compare opted-in and default sibling tools from a delegated iframe | Default sibling visible across origins |
| Typed text differs across engines | Known Chromium divergence | A consumer misinterprets a string | Check callback type and browser text separately, document empty and ambiguous strings | Numeric-looking text changes type after consumer parsing |
| Listener survives detachment | Possible | Duplicate observations after reattach | Exercise split targets and a complete resubscription cycle | Detached observer receives an event |
| Later work prolongs readiness | Possible | Browser delays observation | Capture finite queue tails and test independent pending work | Earlier hold follows a later blocked mutation |

## Rollback

Before release, revert the affected browser, descriptor and queue changes with their tests as a unit and run the previous suite. After release, consumers can omit the schema and origin options or pin the prior package. Preserve the wiki evidence and record any superseding contract.

## Out of scope

Defer annotation and generator extensions, schema inference and enforcement, declarative HTML, client discovery APIs, initial bootstrap guarantees, and authenticated browser-agent observation.

## Verification approach

Run focused VM, widget and Chrome adapter tests, then the full repository check using Flutter 3.47.3. Record commands and output. Use Chrome 158 for origin exposure, Chrome for Testing 159.0.8154.6 for schema discovery and invocation, and 160.0.8195.19 for handle identity and readiness wiring. Read named attributes and invoke original discovered handles in page context with object input. Label direct native probes and package publication evidence separately. A discovery poll measures eventual presence. Use a controlled queue test to establish hold duration.
