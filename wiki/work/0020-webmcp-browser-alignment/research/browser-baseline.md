# Browser baseline before implementation

## Direct native registration and existing Flutter example

On 11 December 2026, Chrome 158.0.8127.108 ran headless with `--enable-features=WebMCP` and an isolated user data directory. A loopback server served the existing `example/build/web` output on `127.0.0.1`. The in-page probe ran in the same context as the example. It embedded the server through `localhost` as a different origin and delegated iframe `tools` permission. From the iframe, it registered the following two synthetic tools and then signaled the parent to query with `getTools({fromOrigins: [iframeOrigin]})`.

```js
const exposedTo = ['http://127.0.0.1:' + location.port];
const base = {description: 'Read synthetic browser probe.', execute: async () => ({value: 3})};
await document.modelContext.registerTool({...base, name: 'descriptor_probe', exposedTo});
await document.modelContext.registerTool({...base, name: 'options_probe'}, {exposedTo});
```

The parent also registered a same-origin probe with a lifetime signal, invoked it with object input, aborted it, and invoked the discovered `example.counter.read` tool with empty object input. Captured DOM output after Chrome exited with code zero follows. Chrome reduces the browser version included in `navigator.userAgent`.

```text
Google Chrome 158.0.8127.108
{"browser":"Chrome/158.0.0.0","context":true}
{"result":"{\"value\":27}","callbackSignal":true,"removed":true}
{"crossOriginDiscovered":["options_probe"]}
{"exampleTool":"example.counter.read","exampleResult":"0","count":3}
```

## Package-specific control

A temporary Flutter entrypoint used `WebMcpNativePublisher` to register three read-only synthetic tools. `audit.empty` used an explicit empty origin list, `audit.private` omitted it, and `audit.public` listed the parent origin. The entrypoint was built with Flutter 3.47.3 using `flutter build web --no-pub --no-web-resources-cdn` and served through the same two loopback origins with `allow="tools"`. An isolated Playwright session used Chrome 158.0.8127.108 with `--enable-features=WebMCP`. Both the default parent query and the explicit parent query returned empty, although all three tools were visible inside the iframe.

```text
Chrome 158.0.8127.108
{"phase":"attached","localNames":["audit.empty","audit.private","audit.public"],"readinessMethod":"undefined","readiness":[],"defaultNames":[],"explicitNames":[],"publicSchema":null,"value":null,"hasSource":false}
Native browser assertions passed.
```

## Native result serialization controls

Chrome for Testing 159.0.8154.6 and 160.0.8195.19 both ran the direct API fixture with `--enable-features=WebMCP` on a loopback origin. The fixture registered a synthetic tool for each value under its declared schema, found the registered browser handle, and called `executeTool` with an empty object. Both versions returned the same text for these inputs. The fixture observed the authored schema on discovery in both versions.

```text
{"schema":{"type":"object"},"callbackValue":{"value":12},"wire":"{\"value\":12}"}
{"schema":{"type":"array"},"callbackValue":[1,"sample"],"wire":"[1,\"sample\"]"}
{"schema":{"type":"string"},"callbackValue":"sample","wire":"sample"}
{"schema":{"type":"string"},"callbackValue":"42","wire":"42"}
{"schema":{"type":"string"},"callbackValue":"","wire":"Operation succeeded"}
{"schema":{"type":"number"},"callbackValue":7,"wire":"7"}
{"schema":{"type":"boolean"},"callbackValue":false,"wire":"false"}
{"schema":{"type":"null"},"callbackValue":null,"wire":"null"}
```

## Direct native activity and input transition

The same headless loopback setup registered `read_probe`, called its original discovered handle with object and legacy string input, and collected `toolactivated` events from both candidate targets. The current browser rejected the historical string payload before the activation event. Chrome 151 activated on `window`, and Chrome 158 and 160 activated on `document.modelContext` for the successful call.

```text
Chrome 151.0.7922.34
{"eventSupport":{"contextActivation":false,"contextCancellation":false,"windowActivation":false,"windowCancellation":false},"attempts":[{"type":"object","error":"UnknownError: Failed to parse input arguments"},{"type":"string","result":"{\"ready\":true}"}],"events":[{"target":"window","event":"toolactivated","name":"read_probe"},{"target":"window","event":"toolactivated","name":"read_probe"}]}
Chrome 158.0.8127.108
{"eventSupport":{"contextActivation":true,"contextCancellation":true,"windowActivation":false,"windowCancellation":false},"attempts":[{"type":"object","result":"{\"ready\":true}"},{"type":"string","error":"TypeError: Failed to execute 'executeTool' on 'ModelContext': parameter 2 is not of type 'object'."}],"events":[{"target":"context","event":"toolactivated","name":"read_probe"}]}
Chrome 160.0.8195.19
{"eventSupport":{"contextActivation":true,"contextCancellation":true,"windowActivation":false,"windowCancellation":false},"attempts":[{"type":"object","result":"{\"ready\":true}"},{"type":"string","error":"TypeError: Failed to execute 'executeTool' on 'ModelContext': parameter 2 is not of type 'object'."}],"events":[{"target":"context","event":"toolactivated","name":"read_probe"}]}
```
