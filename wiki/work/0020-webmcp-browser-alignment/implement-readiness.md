# Group C implementation

## AC-006

The publisher announces one captured mutation queue tail for a nonempty startup snapshot and one for each observed addition or removal. It announces each tail synchronously after queuing the covered work. The queue retains its serial order. The VM tests gate startup and live registrations independently, prove a later blocked registration does not extend startup readiness, check that removal aborts its registration before its readiness settles, and keep an invocation pending while all three signals settle. A separate VM test rejects a gated registration and verifies that its signal settles while the next registration stays pending. Empty startup produces no signal. [Publisher](../../../lib/src/transport/webmcp_native_publisher.dart) · [VM tests](../../../test/native_publisher_test.dart)

## AC-007

The optional capability lives in an internal source. The browser boundary checks that `waitForToolsUntil` is callable and calls it with the current model context as receiver and a JavaScript promise for the captured work. The adapter catches synchronous hook errors. The Chrome fixture verifies receiver identity, promise type and timing, and registration cleanup with missing, noncallable and synchronously throwing hooks. The existing VM boundary implements only `WebMcpNativeBoundary` and remains covered by the focused suite. [Capability](../../../lib/src/transport/native_publisher_readiness.dart) · [Browser adapter](../../../lib/src/transport/native_publisher_boundary_web.dart) · [Browser tests](../../../test/transport_web_browser_test.dart)

## Formatter and analyzer

```text
$ /Users/ortalcohen/fvm/versions/3.47.3/bin/cache/dart-sdk/bin/dart format lib/src/transport/native_publisher_readiness.dart lib/src/transport/webmcp_native_publisher.dart lib/src/transport/native_publisher_boundary_web.dart test/native_publisher_test.dart test/transport_web_browser_test.dart
Formatted 5 files (0 changed) in 0.04 seconds.

$ /Users/ortalcohen/fvm/versions/3.47.3/bin/cache/dart-sdk/bin/dart analyze --fatal-infos --fatal-warnings lib/src/transport/native_publisher_readiness.dart lib/src/transport/webmcp_native_publisher.dart lib/src/transport/native_publisher_boundary_web.dart test/native_publisher_test.dart test/transport_web_browser_test.dart
Analyzing native_publisher_readiness.dart, webmcp_native_publisher.dart, native_publisher_boundary_web.dart, native_publisher_test.dart, transport_web_browser_test.dart...
No issues found!
```

## VM tests

```text
$ PATH=/Users/ortalcohen/fvm/versions/3.47.3/bin:$PATH flutter test --no-pub --reporter expanded test/native_publisher_test.dart
00:00 +0: absent browser remains local-only without registration attempts
00:00 +1: attach mirrors snapshot and later mutations without duplication
00:00 +2: detach is idempotent and reset is a cleanup safety net
00:00 +3: readiness follows finite snapshot, addition and removal tails
00:00 +4: failed registration releases readiness and later work runs
[…]
00:00 +23: All tests passed!
```

## Chrome tests

```text
$ PATH=/Users/ortalcohen/fvm/versions/3.47.3/bin:$PATH flutter test --no-pub --platform chrome --reporter expanded test/transport_web_browser_test.dart
00:00 +0: reports modelContext absent when the marker is missing
00:00 +1: reports modelContext present without publishing registry changes
00:00 +2: native readiness calls the context with a publication promise
00:00 +3: native readiness absent allows publication and cleanup
00:00 +4: native readiness noncallable allows publication and cleanup
00:00 +5: native readiness throwing allows publication and cleanup
[…]
00:00 +15: All tests passed!
```

The initial Chrome compile rejected the throwing test stub's inferred `Never` return type at the JavaScript interop boundary. The stub now declares `void`, and the rerun completed with the output above. Both Flutter checks used sandbox escalation for SDK access and the Chrome check used localhost connections. The controlled Chrome fixture verifies the adapter calls and lifecycle. Versioned native WebMCP conformance belongs to Group D.

## Whitespace and hot reload

```text
$ git diff --check -- lib/src/transport/native_publisher_readiness.dart lib/src/transport/webmcp_native_publisher.dart lib/src/transport/native_publisher_boundary_web.dart test/native_publisher_test.dart test/transport_web_browser_test.dart
```

The whitespace check exited zero with no output. Hot reload was attempted through the repository's Dart Tooling Daemon, which reported `No running apps were found on the connected DTD instance(s).` The Chrome test compiled and loaded the changed Dart sources.

## Wiki lint

```text
$ python3 tools/lint_wiki.py
lint_wiki: clean (0 warning(s)).
```
