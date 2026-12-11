# Native output schema and result compatibility

## Question

How should Flutter WebMCP publish an optional author output schema while preserving the existing Dart and browser result contracts?

## Answer

Put optional `outputSchema` beside `inputSchema` on the tool descriptor and forward it as a top-level registration member. Preserve the existing callback behavior for tools that omit the schema. For tools that declare one, emit the normalized JSON value on the schema-aware path and preserve the existing failure object. Top-level strings need explicit compatibility treatment because Chromium still handles them differently from structured values.

## Findings

### Browser registration and invocation have separate types

- Chrome documents optional `outputSchema` from version 159.0.8140.0. The draft declares it as an optional object in `ModelContextTool`, alongside `inputSchema` and independently of registration options or annotations. The browser stores a serialized copy and the discovery descriptor exposes a copy. [Chrome API updates](https://developer.chrome.com/docs/ai/webmcp/updates#chrome_159), [WebMCP draft, tool dictionary](https://webmachinelearning.github.io/webmcp/#modelcontexttool-dictionary), [WebMCP draft, discovery interface](https://webmachinelearning.github.io/webmcp/#tool-interface)
- The draft callback returns a promise of any JSON-serializable JavaScript value. The browser serializes the fulfilled value and `executeTool()` resolves with that JSON text. A JavaScript object is therefore the right logical payload for an object schema, and JSON text passed as a callback string becomes an extra layer of JSON encoding under the draft algorithm. The browser's cancellation and rejection paths are distinct from a resolved application error body. [WebMCP draft, execution](https://webmachinelearning.github.io/webmcp/#dom-modelcontext-executetool)
- Chromium's implementation still JSON-serializes objects, string-coerces primitives, and substitutes a default message for an empty result. Issue #361 independently reports raw string results on 156 and 158 and records the implementation discrepancy. Chrome 159's schema support does not establish a version boundary for switching serialization. Raw maps, lists, and error objects preserve the parsed result on both algorithms. A raw empty string can be replaced in Chromium, and a raw string such as `42` can be parsed as a number by a one-parse client. Raw boolean and null text are parseable. JavaScript serialization may normalize number spelling and object key order, so decoded-value compatibility is the appropriate comparison for structured values. [Chromium implementation](https://github.com/chromium/chromium/blob/main/third_party/blink/renderer/core/script_tools/model_context.cc), [WebMCP issue #361](https://github.com/webmachinelearning/webmcp/issues/361)

### Dart owns the existing JSON and failure contracts

- The publisher's internal handler returns `Future<String>`. It normalizes input and output, enforces the encoded size and depth limits, serializes successful results, and resolves handled failures as `{ok: false, error: {code, retryable, details?}}`. The browser adapter returns a JS string, including its own invalid-input fallback. The conformance fixture parses returned text once. [Publisher invocation](../../../../lib/src/transport/webmcp_native_publisher.dart), [Browser boundary](../../../../lib/src/transport/native_publisher_boundary_web.dart), [Real-browser fixture](../../../../spikes/native-publisher/web/webmcp_fixture.js)
- `WebMcp.invokeTool` returns the handler's Dart value and rethrows handler errors. The publisher's operation tracker retains status, count and timing data. It does not cache or replay results. The page command protocol can replay a cached receipt for an exact repeat and returns that receipt as a map. The schema and conversion belong at the publisher descriptor and browser boundary, leaving receipt identity, replay, and local dispatch semantics intact. [Local registry](../../../../lib/src/webmcp.dart), [Publisher operation tracker](../../../../lib/src/transport/webmcp_native_publisher.dart), [Page receipt replay](../../../../lib/src/page/webmcp_page.dart)
- Retain the current JSON safety checks and the separate error branch even if implementation decodes the publisher's already-encoded text at the web boundary or changes the internal invocation return type. The same browser conversion must cover success, publisher-generated failure, and browser-adapter fallback. Large integer precision needs an explicit compatibility check before promising identical native JS values for all Dart integers. The normalizer currently permits Dart integers without applying a JS safe-integer limit. [Publisher result normalization](../../../../lib/src/transport/webmcp_native_publisher.dart), [Browser adapter fallback](../../../../lib/src/transport/native_publisher_boundary_web.dart)

### Author configuration belongs with tool schema metadata

- `WebMcpTool` and its decoded-arguments factory already carry input schema and descriptor metadata. `WebMcpAction` constructs tools through both factories and captures descriptor metadata at first mount. `WebMcpPage` rebuilds descriptors when it wraps generated/domain tools. Any added schema property needs forwarding at these copy points. Preserve the distinction between absent and empty schema, since an empty object is a valid explicit schema. The existing input descriptor copies only the outer map. For a stable output descriptor, snapshot nested JSON maps and lists or explicitly document nested mutation semantics. Native registration should send the field as a JSON-compatible JS object. [Tool descriptor](../../../../lib/src/webmcp_tool.dart), [Widget action](../../../../lib/src/widgets/webmcp_action.dart), [Page wrapper](../../../../lib/src/page/webmcp_page.dart), [Registration data](../../../../lib/src/transport/native_publisher_boundary.dart)
- If generated tools are included, an optional const map belongs on `WebMcpDomainAction` metadata and must pass explicitly through the generator into each emitted `WebMcpTool`. The current annotation forwards title, debugging and origin hints. The generator already emits Dart literals and can reuse that logic when it reads JSON-compatible annotation constants. Runtime inference from Dart return types would not describe arbitrary maps, handler failures or the wrapper's return variants. [Domain annotation](../../../../packages/webmcp_flutter_annotations/lib/webmcp_flutter_annotations.dart), [Generator](../../../../packages/webmcp_flutter_generator/lib/src/webmcp_domain_action_generator.dart)
- Resolved failure objects are visible to agents as returned values. If an author schema describes only success, the preserved error object can fail a consumer's schema validation. Document that schema-aware tools should describe any expected resolved failure variants, or make the published schema explicitly accept the existing failure shape if the API is defined as accepting a success-only schema. Exact author-schema forwarding is simpler if the author owns the complete schema. Do not promise browser enforcement. Chrome delegates validation to agents for now and issue #92 is open. [Chrome imperative API](https://developer.chrome.com/docs/ai/webmcp/imperative-api#output_schema_optional), [WebMCP issue #92](https://github.com/webmachinelearning/webmcp/issues/92)

## Options considered

| Option | Cost and consequence |
| --- | --- |
| Forward the schema and retain pre-encoded text for every tool | Low change. A callback returning JSON text is a string and cannot honestly advertise structured output. The draft also double-encodes that text. |
| Switch every tool to normalized native JS JSON values | Makes structured results and failures match the draft's one-parse rule. Changes the effective result of existing string-returning tools on current Chromium. |
| Keep the existing encoding for omitted schemas and convert explicitly opted-in tool results | Preserves existing tool behavior and puts schema-aware conversion behind an author-selected change. Verify schema-aware top-level string behavior separately on Chromium. |
| Use a JSON-serializable object wrapper for schema-aware string results | A boxed JavaScript string or an object whose JSON serialization yields the string could give both Chromium and the draft quoted JSON text. The direct callback result has an object type, so this requires explicit validation against the intended browser and consumer behavior before adoption. |

## Constraints

- Tool descriptors remain additive, with the current Dart handler signatures and local invocation semantics.
- Existing native limits, sanitized errors, details checks and receipt replay continue to apply.
- Chrome's schema feature milestone does not prove its return serialization semantics or a consumer's validation behavior.
- Initial verification should separately observe the exact callback value, discovered schema, exact browser result and result after one parse. Browser evidence should cover object, list, ordinary and ambiguous strings, empty string, number, boolean, null and safe failures on JS and Wasm where available.

## Unresolved

- [UNRESOLVED: Which exact Chrome 159 and 160 builds are available for real-browser verification of declared schema discovery and top-level string compatibility?]
- [UNRESOLVED: Should schema-aware top-level strings be explicitly documented as subject to Chromium's divergence, or does the plan require an adapter with verified one-parse compatibility?]
- [UNRESOLVED: Does the planned author API accept a complete callback schema or a success-only schema with publisher-added error alternatives?]

## Sources

- [WebMCP Draft Community Group Report, 10 December 2026](https://webmachinelearning.github.io/webmcp/), consulted 11 December 2026.
- [Chrome WebMCP API updates, 26 November 2026](https://developer.chrome.com/docs/ai/webmcp/updates), consulted 11 December 2026.
- [Chrome imperative API, updated 26 November 2026](https://developer.chrome.com/docs/ai/webmcp/imperative-api), consulted 11 December 2026.
- [Validation ownership, issue #92, opened 17 February 2026](https://github.com/webmachinelearning/webmcp/issues/92), consulted 11 December 2026.
- [Result serialization discrepancy, issue #361, opened 23 October 2026](https://github.com/webmachinelearning/webmcp/issues/361), consulted 11 December 2026.
- [Chromium main, ModelContext](https://github.com/chromium/chromium/blob/main/third_party/blink/renderer/core/script_tools/model_context.cc), consulted 11 December 2026.
- Repository sources linked above, consulted 11 December 2026.
