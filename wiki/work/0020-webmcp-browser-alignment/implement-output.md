# Group B implementation

## AC-003

Manual and decoded tools snapshot the outer `outputSchema` map and expose an immutable view of that snapshot. Plain and decoded actions snapshot it when constructed and forward it at first mount. Both branches of the page's domain tool wrapper copy the schema to the published descriptor. Each path preserves explicit empty maps and omission. VM and widget tests clear the original map, check nested object identity, and verify that the published descriptor rejects outer mutation. [Tool](../../../lib/src/webmcp_tool.dart) · [Action](../../../lib/src/widgets/webmcp_action.dart) · [Page](../../../lib/src/page/webmcp_page.dart) · [Registry tests](../../../test/registry_test.dart) · [Action tests](../../../test/widget_layer_test.dart) · [Page tests](../../../test/page/webmcp_page_test.dart)

## AC-004

The registration helper includes the authored output schema when provided. The browser boundary puts that schema in the native definition, including an explicit empty object. It serializes this new field and uses standard JavaScript JSON parsing to preserve every own property, including nested `__proto__` keys. The browser fixture checks omission and exact JSON structure and verifies that a nonserializable schema fails with the existing `registrationFailed` classification. [Registration helper](../../../lib/src/transport/native_publisher_boundary.dart) · [Browser adapter](../../../lib/src/transport/native_publisher_boundary_web.dart) · [Browser tests](../../../test/transport_web_browser_test.dart)

## AC-005 and AC-009

The native publisher still normalizes and bounds JSON before returning its `Future<String>`. For schema-aware tools, the browser boundary parses that encoded result as native JavaScript JSON. It uses the same conversion for safe boundary fallback. Browser tests invoke callbacks registered by the real publisher and check objects, arrays, ordinary and empty strings, numeric-looking strings, numbers, booleans and JavaScript null. They check exact allowlisted output for both handler failure and a structured domain error, and cause the browser signal lookup to throw to exercise the adapter fallback. Each case also checks the previous encoded result for schema-less callbacks. The callback at the byte limit succeeds. Output above the byte limit, over the depth limit, containing an unsupported Dart object, or containing a non-finite number resolves to the sanitized `invalidOutput` error. The VM test verifies local dispatch returns the same Dart object. [Browser adapter](../../../lib/src/transport/native_publisher_boundary_web.dart) · [Browser tests](../../../test/transport_web_browser_test.dart) · [Registry tests](../../../test/registry_test.dart)

## Focused checks

```text
$ /Users/ortalcohen/fvm/versions/3.47.3/bin/cache/dart-sdk/bin/dart format --output=none --set-exit-if-changed lib/src/webmcp_tool.dart lib/src/widgets/webmcp_action.dart lib/src/page/webmcp_page.dart lib/src/transport/native_publisher_boundary.dart lib/src/transport/native_publisher_boundary_web.dart test/registry_test.dart test/widget_layer_test.dart test/page/webmcp_page_test.dart test/transport_web_browser_test.dart
Formatted 9 files (0 changed) in 0.39 seconds.

$ /Users/ortalcohen/fvm/versions/3.47.3/bin/cache/dart-sdk/bin/dart analyze --fatal-infos --fatal-warnings lib/src/webmcp_tool.dart lib/src/widgets/webmcp_action.dart lib/src/page/webmcp_page.dart lib/src/transport/native_publisher_boundary.dart lib/src/transport/native_publisher_boundary_web.dart test/registry_test.dart test/widget_layer_test.dart test/page/webmcp_page_test.dart test/transport_web_browser_test.dart
Analyzing webmcp_tool.dart, webmcp_action.dart, webmcp_page.dart, native_publisher_boundary.dart, native_publisher_boundary_web.dart, registry_test.dart, widget_layer_test.dart, webmcp_page_test.dart, transport_web_browser_test.dart...
No issues found!

$ PATH=/Users/ortalcohen/fvm/versions/3.47.3/bin:$PATH flutter test --no-pub --reporter expanded test/registry_test.dart test/widget_layer_test.dart test/page/webmcp_page_test.dart test/native_publisher_test.dart
00:01 +113: /Users/ortalcohen/Documents/GitHub/flutter_webmcp/test/page/webmcp_page_test.dart: page wrapper copies output schema with callHandler=false
00:01 +114: /Users/ortalcohen/Documents/GitHub/flutter_webmcp/test/page/webmcp_page_test.dart: page wrapper copies output schema with callHandler=true
00:01 +115: /Users/ortalcohen/Documents/GitHub/flutter_webmcp/test/page/webmcp_page_test.dart: disposing a page removes owned endpoints and remounts fresh
00:01 +116: All tests passed!

$ PATH=/Users/ortalcohen/fvm/versions/3.47.3/bin:$PATH flutter test --no-pub --platform chrome --reporter expanded test/transport_web_browser_test.dart
00:00 +0: loading /Users/ortalcohen/Documents/GitHub/flutter_webmcp/test/transport_web_browser_test.dart
00:00 +0: reports modelContext absent when the marker is missing
00:00 +1: reports modelContext present without publishing registry changes
00:00 +2: native registration and execution use independent signals
00:00 +3: native origin options preserve omission, empty and populated lists
00:00 +4: native output schema preserves omission, empty and authored maps
00:00 +5: publisher callbacks return bounded native values when opted in
00:00 +6: activity targets with activation=true and cancellation=true
00:00 +7: activity targets with activation=false and cancellation=false
00:00 +8: activity targets with activation=true and cancellation=false
00:00 +9: activity targets with activation=false and cancellation=true
00:00 +10: native boundary leaves window activity unsubscribed without context
00:00 +11: All tests passed!

$ cd example
$ PATH=/Users/ortalcohen/fvm/versions/3.47.3/bin:$PATH flutter run --no-pub -d chrome
Launching lib/main.dart on Chrome in debug mode...
Starting application from main method in:
org-dartlang-app:///web_entrypoint.dart.
```

Pressing `r` in the debug session produced the following output. The session then ended with `q`.

```text
Performing hot reload...                                           353ms
Reloaded application in 354ms.
Application finished.
```

## Handoff

The five source files and four test files linked above changed in Group B. Focused checks have no outstanding blockers. Group D owns the full repository suite and versioned native-browser evidence.
