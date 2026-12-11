# Group A implementation

## AC-001

The browser adapter removes `exposedTo` from the metadata used for the native definition and passes it in the options dictionary beside the registration's lifetime signal. The browser fixture checks absent, empty and populated values in both arguments and verifies that aborting each registration aborts its signal. It also checks the public flat helper for all three inputs. [Browser adapter](../../../lib/src/transport/native_publisher_boundary_web.dart) · [Browser tests](../../../test/transport_web_browser_test.dart)

## AC-002

The adapter checks `ontoolactivated` and `ontoolcancel` independently on the model context. Each advertised event uses the context when it is an event target, with window used for the other cases where a context exists. Teardown uses the stored target and callback for each event. The fixture dispatches both event kinds on both targets in four configurations, checks missing and non-string names, and verifies detached and reattached delivery. It also exercises a context that advertises a handler without being an event target and checks that cancellation activity leaves a pending execution signal and the registration signal untouched. [Browser adapter](../../../lib/src/transport/native_publisher_boundary_web.dart) · [Browser tests](../../../test/transport_web_browser_test.dart)

## Focused checks

```text
$ /Users/ortalcohen/fvm/versions/3.47.3/bin/cache/dart-sdk/bin/dart format lib/src/transport/native_publisher_boundary_web.dart test/transport_web_browser_test.dart
Formatted 2 files (0 changed) in 0.02 seconds.

$ /Users/ortalcohen/fvm/versions/3.47.3/bin/cache/dart-sdk/bin/dart analyze --fatal-infos --fatal-warnings lib/src/transport/native_publisher_boundary_web.dart test/transport_web_browser_test.dart
Analyzing native_publisher_boundary_web.dart, transport_web_browser_test.dart...
No issues found!

$ PATH=/Users/ortalcohen/fvm/versions/3.47.3/bin:$PATH flutter test --no-pub --platform chrome --reporter expanded test/transport_web_browser_test.dart
00:00 +0: reports modelContext absent when the marker is missing
00:00 +1: reports modelContext present without publishing registry changes
00:00 +2: native registration and execution use independent signals
00:00 +3: native origin options preserve omission, empty and populated lists
00:00 +4: activity targets with activation=true and cancellation=true
00:00 +5: activity targets with activation=false and cancellation=false
00:00 +6: activity targets with activation=true and cancellation=false
00:00 +7: activity targets with activation=false and cancellation=true
00:00 +8: native boundary leaves window activity unsubscribed without context
00:00 +9: All tests passed!

$ git diff --check -- lib/src/transport/native_publisher_boundary_web.dart test/transport_web_browser_test.dart
```

The Chrome check used the controlled browser fixture and required sandbox escalation for the Flutter SDK cache. The whitespace check exited zero with no output. The repository Dart Tooling Daemon reported no connected application for hot reload. The Chrome test compiled and loaded the changed boundary. Versioned native WebMCP conformance remains in Group D.
