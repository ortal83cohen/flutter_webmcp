# Implementation review — round 01

- Work item: 0020-webmcp-browser-alignment
- Reviewed artifact: Working tree against `13194aa`, including the new readiness interface and ADR 0007
- Reviewer: implementation-validator
- Date: 2026-12-11

## Verdict

**FAIL**

AC-002 requires the activity listener to discard malformed names. The Flutter publisher delivered activation observations for an empty name and a whitespace-only name on Chrome 160. The other nine criteria passed.

## Verification performed

### Repository and adapter suites

I ran both commands from the repository root with Flutter 3.47.3. The full check exited zero and produced these stage and test summaries. The full-check dependency refresh touched the two generator package lockfiles.

```sh
export PATH="$HOME/fvm/versions/3.47.3/bin:$PATH"
bash tools/check.sh > /tmp/flutter-webmcp-audit.BlrjeA/independent-check.log 2>&1
rg 'Stage [0-9]+ passed|All tests passed' /tmp/flutter-webmcp-audit.BlrjeA/independent-check.log
```

```text
Stage 1 passed: wiki lint
Stage 2 passed: dependencies
Stage 3 passed: format
Stage 4 passed: analysis
00:01 +166: All tests passed!
00:01 +54: All tests passed!
00:00 +8: All tests passed!
00:00 +4: All tests passed!
Stage 5 passed: tests
Stage 6 passed: build
All tests passed
Stage 7 passed: version bump test
All tests passed
Stage 8 passed: occupied pub.dev versions test
```

```sh
flutter test --no-pub --platform chrome --reporter expanded test/transport_web_browser_test.dart
```

```text
00:00 +2: native readiness calls the context with a publication promise
00:00 +3: native readiness absent allows publication and cleanup
00:00 +4: native readiness noncallable allows publication and cleanup
00:00 +5: native readiness throwing allows publication and cleanup
00:00 +6: native registration and execution use independent signals
00:00 +7: native origin options preserve omission, empty and populated lists
00:00 +8: native output schema preserves omission, empty and authored maps
00:00 +9: publisher callbacks return bounded native values when opted in
00:00 +10: activity targets with activation=true and cancellation=true
00:00 +11: activity targets with activation=false and cancellation=false
00:00 +12: activity targets with activation=true and cancellation=false
00:00 +13: activity targets with activation=false and cancellation=true
00:00 +14: native boundary leaves window activity unsubscribed without context
00:00 +15: All tests passed!
```

### Native browser runs

Each package fixture run enabled `WebMCP`, delegated `tools` to the cross-origin Flutter iframe and executed the original discovered `Tool` handle. All four commands exited zero. The variable assignments below normalize machine-specific paths.

```sh
audit=/tmp/flutter-webmcp-audit.BlrjeA
chrome158='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
chrome159="$HOME/Library/Caches/ms-playwright/chromium-1255/chrome-mac-arm64/Google Chrome for Testing.app/Contents/MacOS/Google Chrome for Testing"
chrome160="$audit/chrome160/chrome-headless-shell-mac-arm64/chrome-headless-shell"
node "$audit/run-browser.mjs" "$chrome158" "$audit/fixture-final" updated
node "$audit/run-browser.mjs" "$chrome159" "$audit/fixture-final" updated
node "$audit/run-browser.mjs" "$chrome160" "$audit/fixture-final" updated
node "$audit/run-browser.mjs" "$chrome160" "$audit/fixture-wasm" updated
```

Output excerpts, in command order:

```text
Chrome 158.0.8127.108
{"runtimeAssets":["main.dart.js"]}
Native browser assertions passed.
Chrome 159.0.8154.6
{"runtimeAssets":["main.dart.js"]}
Native browser assertions passed.
Chrome 160.0.8195.19
{"phase":"attached","localNames":["audit.empty","audit.private","audit.public"],"readinessMethod":"function","readiness":[{"settled":true}],"activity":[],"defaultNames":[],"explicitNames":["audit.public"],"publicSchema":{"type":"object","properties":{"measurement":{"type":"integer"}}},"value":"{\"measurement\":42}","handle":"Tool","hasSource":true}
{"phase":"removed","localNames":["audit.empty","audit.late","audit.private"],"readinessMethod":"function","readiness":[{"settled":true},{"settled":true},{"settled":true}],"activity":[{"kind":"started","name":"audit.public"}],"remaining":[],"staleResult":"NotFoundError"}
{"runtimeAssets":["main.dart.js"]}
Native browser assertions passed.
Chrome 160.0.8195.19
{"runtimeAssets":["main.dart.mjs","main.dart.wasm"]}
Native browser assertions passed.
```

I also ran the direct browser API fixture against Chrome 159 and 160. Both produced the following primitive results:

```sh
node "$audit/probe-output.mjs" "$chrome159" "$chrome160"
```

```text
{"schema":{"type":"string"},"callbackValue":"42","wire":"42"}
{"schema":{"type":"string"},"callbackValue":"","wire":"Operation succeeded"}
{"schema":{"type":"number"},"callbackValue":7,"wire":"7"}
{"schema":{"type":"boolean"},"callbackValue":false,"wire":"false"}
{"schema":{"type":"null"},"callbackValue":null,"wire":"null"}
```

### Independent malformed-name probe

Using `node --input-type=module`, I launched the same Chrome 160 JavaScript fixture and waited for its removal report. In the still-attached Flutter frame I replaced the fixture's JavaScript activity recorder, dispatched five synthetic events on the advertised target and printed the Dart publisher listener's observations. The evaluated command was:

```js
console.log(JSON.stringify(await frame.evaluate(() => {
  const received = [];
  window.auditActivity = (kind, name) => received.push({kind, name});
  const context = document.modelContext;
  for (const name of [undefined, 7, '', '   ', 'audit.valid']) {
    const event = new Event('toolactivated');
    if (name !== undefined) Object.defineProperty(event, 'toolName', {value: name});
    ('ontoolactivated' in context ? context : window).dispatchEvent(event);
  }
  return received;
})));
```

```text
Chrome 160.0.8195.19
[{"kind":"started","name":""},{"kind":"started","name":"   "},{"kind":"started","name":"audit.valid"}]
```

## Per-criterion results

| Criterion | Result | Evidence (file:line) | Negative case exercised |
|---|---|---|---|
| AC-001 | pass | `lib/src/transport/native_publisher_boundary_web.dart:90`, `test/transport_web_browser_test.dart:335` | All three lists tested. Omission produced no option, no definition carried exposure, and abort changed the live registration signal. |
| AC-002 | fail | `lib/src/transport/native_publisher_boundary_web.dart:210`, `test/transport_web_browser_test.dart:319`, `test/transport_web_browser_test.dart:633` | Wrong targets, missing and numeric names, unsubscribe and absent context were silent. Activity cancellation left execution live. Blank string names nevertheless reached the listener in the independent probe. |
| AC-003 | pass | `test/registry_test.dart:924`, `test/widget_layer_test.dart:65`, `test/page/webmcp_page_test.dart:1159` | Manual and decoded descriptors, both action branches and both page wrappers retained a shallow snapshot after caller mutation. Outer mutation threw, and omission yielded null. |
| AC-004 | pass | `lib/src/transport/native_publisher_boundary_web.dart:103`, `test/transport_web_browser_test.dart:405` | An omitted schema had no property. An empty schema and a nested schema containing an own `__proto__` key compared equal without an added branch. Non-JSON schema data failed registration. |
| AC-005 | pass | `lib/src/transport/native_publisher_boundary_web.dart:161`, `test/transport_web_browser_test.dart:529`, `test/transport_web_browser_test.dart:567` | Typed callback and encoded-text control exercised every required JSON type. Private handler and browser exception text did not appear in the exact error envelopes. |
| AC-006 | pass | `lib/src/transport/webmcp_native_publisher.dart:214`, `test/native_publisher_test.dart:286`, `test/native_publisher_test.dart:315` | Later blocked work and an unresolved execution did not extend the earlier promise. Registration rejection settled its promise, and the next registration ran. |
| AC-007 | pass | `lib/src/transport/native_publisher_boundary_web.dart:54`, `lib/src/transport/native_publisher_readiness.dart:2`, `test/transport_web_browser_test.dart:116`, `test/native_publisher_test.dart:205` | The JavaScript receiver and promise were verified. Absent, noncallable and synchronously throwing hooks permitted publication and cleanup. The older boundary still worked. |
| AC-008 | pass | `wiki/work/0020-webmcp-browser-alignment/04-verification.md:14`, `wiki/work/0020-webmcp-browser-alignment/04-verification.md:23`, `wiki/work/0020-webmcp-browser-alignment/04-verification.md:32`, `wiki/work/0020-webmcp-browser-alignment/04-verification.md:41` | Independent package fixture repeats found only the explicitly shared tool cross-origin. Removal left no shared tool and executing the stale handle gave `NotFoundError`. The 160 readiness observations establish hook wiring and settlement. |
| AC-009 | pass | `lib/src/transport/webmcp_native_publisher.dart:396`, `test/transport_web_browser_test.dart:613`, `test/registry_test.dart:964` | Typed and legacy calls rejected oversized, excessively nested, unsupported and non-finite results. The exact byte boundary succeeded. Local dispatch preserved the original Dart object. Both required suites exited zero. |
| AC-010 | pass | `README.md:562`, `README.md:579`, `wiki/product/webmcp-contract.md:170`, `wiki/product/webmcp-contract.md:217`, `wiki/adr/0007-webmcp-browser-alignment.md:36` | Both public documents explain origin delegation, shallow ownership, full result shapes, consumer validation, startup timing and scope. The direct browser probe confirmed ambiguous numeric-looking strings and the empty-string substitution. Neither document promises an agent discovery time. |

## Findings

### F-001 — Blank activity names reach publisher listeners

- Severity: BLOCKER
- Location: `lib/src/transport/native_publisher_boundary_web.dart:211`
- Criterion affected: AC-002
- Observation: The filter accepts any JavaScript string. Both empty and whitespace-only values reached the actual Flutter listener. The missing-property and numeric controls were ignored.
- Why it matters: AC-002 explicitly requires silence on malformed names. Both observed strings violate the documented tool-name grammar at `wiki/product/webmcp-contract.md:15`. An application observing activity therefore receives notifications that cannot name a registered package tool.

## Recurrence check

- Previous round: none — first round
- Recurring findings: none
- Oscillating: no

## Routing

| Finding | Belongs to phase |
|---|---|
| F-001 | Implement |
