# Verification: Align native publication with current WebMCP browsers

## Native Flutter browser fixture

The fixture registered `audit.public` with an explicit caller origin and an object schema, `audit.private` with the origin list omitted, and `audit.empty` with an explicit empty list. A local `127.0.0.1` parent embedded the Flutter build on `localhost` with `allow="tools"`. The parent queried with and without `fromOrigins` and passed the original `Tool` to `executeTool` with an object argument. It then instructed the Flutter fixture to unregister the shared tool and register a private replacement. The parent repeated discovery and attempted to execute the old handle. Chrome launched with `--enable-features=WebMCP` and an isolated Playwright context in each run.

The fixture entrypoint used `WebMcpNativePublisher`, recorded its activity notifications, and emitted the settled state of the native readiness promises by wrapping `document.modelContext.waitForToolsUntil` and passing each promise to the original browser API. Each instrumented readiness promise settled. The in-page probe verified hook wiring and eventual publication. Browser-agent observation timing requires a separate agent test.

From `example/`, Flutter 3.47.3 compiled the temporary fixture with `flutter build web --no-pub --no-web-resources-cdn --target=<entrypoint> --dart-define=AUDIT_PARENT=http://127.0.0.1:39183 --output=<fixture>`. The Wasm fixture added `--wasm` and verified that Chrome fetched `main.dart.wasm` and its module loader. The only build warning was the fixture's unused Cupertino font asset.

### Chrome 158 JavaScript fixture

```text
Chrome 158.0.8127.108
{"phase":"attached","localNames":["audit.empty","audit.private","audit.public"],"readinessMethod":"undefined","readiness":[],"activity":[],"defaultNames":[],"explicitNames":["audit.public"],"publicSchema":null,"value":"{\"measurement\":42}","handle":"Tool","hasSource":false}
{"phase":"removed","localNames":["audit.empty","audit.late","audit.private"],"readinessMethod":"undefined","readiness":[],"activity":[{"kind":"started","name":"audit.public"}],"remaining":[],"staleResult":"NotFoundError"}
Native browser assertions passed.
```

### Chrome 159 JavaScript fixture

```text
Chrome 159.0.8154.6
{"phase":"attached","localNames":["audit.empty","audit.private","audit.public"],"readinessMethod":"undefined","readiness":[],"activity":[],"defaultNames":[],"explicitNames":["audit.public"],"publicSchema":{"type":"object","properties":{"measurement":{"type":"integer"}}},"value":"{\"measurement\":42}","handle":"Tool","hasSource":false}
{"phase":"removed","localNames":["audit.empty","audit.late","audit.private"],"readinessMethod":"undefined","readiness":[],"activity":[{"kind":"started","name":"audit.public"}],"remaining":[],"staleResult":"NotFoundError"}
Native browser assertions passed.
```

### Chrome 160 JavaScript fixture

```text
Chrome 160.0.8195.19
{"phase":"attached","localNames":["audit.empty","audit.private","audit.public"],"readinessMethod":"function","readiness":[{"settled":true}],"activity":[],"defaultNames":[],"explicitNames":["audit.public"],"publicSchema":{"type":"object","properties":{"measurement":{"type":"integer"}}},"value":"{\"measurement\":42}","handle":"Tool","hasSource":true}
{"phase":"removed","localNames":["audit.empty","audit.late","audit.private"],"readinessMethod":"function","readiness":[{"settled":true},{"settled":true},{"settled":true}],"activity":[{"kind":"started","name":"audit.public"}],"remaining":[],"staleResult":"NotFoundError"}
Native browser assertions passed.
```

### Chrome 160 Wasm fixture

```text
Chrome 160.0.8195.19
{"phase":"attached","localNames":["audit.empty","audit.private","audit.public"],"readinessMethod":"function","readiness":[{"settled":true}],"activity":[],"defaultNames":[],"explicitNames":["audit.public"],"publicSchema":{"type":"object","properties":{"measurement":{"type":"integer"}}},"value":"{\"measurement\":42}","handle":"Tool","hasSource":true}
{"phase":"removed","localNames":["audit.empty","audit.late","audit.private"],"readinessMethod":"function","readiness":[{"settled":true},{"settled":true},{"settled":true}],"activity":[{"kind":"started","name":"audit.public"}],"remaining":[],"staleResult":"NotFoundError"}
{"runtimeAssets":["main.dart.mjs","main.dart.wasm"]}
Native browser assertions passed.
```

The pre-change package and independent browser API comparisons are in [the baseline record](research/browser-baseline.md).

## Full repository check

The command `bash tools/check.sh` exited zero with Flutter 3.47.3. It ran the root, example, generator and generated-consumer suites. The combined log retains their command output with local absolute paths normalized. [Command output](verification-check-output.txt)

```text
Stage 1 passed: wiki lint
Stage 2 passed: dependencies
Stage 3 passed: format
Stage 4 passed: analysis
Stage 5 passed: tests
Stage 6 passed: build
Stage 7 passed: version bump test
Stage 8 passed: occupied pub.dev versions test
```

## Chrome adapter suite

`flutter test --no-pub --platform chrome --reporter expanded test/transport_web_browser_test.dart` exited zero. The tests control the JavaScript boundary in an isolated browser. [Command output](verification-check-output.txt)

```text
00:00 +15: All tests passed!
```

## Flutter debug reload

The example started from the current source with `flutter run --no-pub -d chrome --web-browser-flag=--headless --web-browser-flag=--enable-features=WebMCP` and reloaded on the standard `r` command.

```text
Performing hot reload...                                           157ms
Reloaded application in 158ms.
```

The preceding debug hot restart reported `Trying to render a disposed EngineFlutterView.` and restarted. A headless restart from an independent clean `HEAD` checkout also logged a Flutter engine lifecycle error after restarting. The release JavaScript and Wasm fixture runs above exercised fresh browser starts and tool execution.
