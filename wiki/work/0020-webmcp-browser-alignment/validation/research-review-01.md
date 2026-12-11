---
id: "0020-webmcp-browser-alignment-research-review-01"
title: "WebMCP browser alignment research review, round 01"
status: active
owner: research-validator
last_verified: 2026-12-11
applies_to: ["wiki/work/0020-webmcp-browser-alignment/00-research.md"]
summary: "The primary sources support the design choices. The preliminary Chrome 158 observation lacks reproducible evidence."
---

# Research review — round 01

- Work item: 0020-webmcp-browser-alignment
- Reviewed artifact: `wiki/work/0020-webmcp-browser-alignment/00-research.md` and its three cited research streams
- Reviewer: research-validator
- Date: 2026-12-11

## Verdict

**CONDITIONAL**

The source-backed registration, event, output and readiness conclusions hold. Two specific Chrome 158 results lack a reproducible probe record in the reviewed artifacts.

## Verification performed

The Chrome updates and the Community Group draft both carry a 10 December 2026 date. The imperative guide places origin exposure in registration options and requires the consumer to request the producing origin. Chrome gives build-specific milestones for the activity event migration, output schema, discovery handles and readiness hook. The draft distinguishes in-page discovery from agent observations. [Chrome updates](https://developer.chrome.com/docs/ai/webmcp/updates) · [Origin exposure](https://developer.chrome.com/docs/ai/webmcp/imperative-api#origin_exposure) · [WebMCP draft](https://webmachinelearning.github.io/webmcp/)

The Chromium callback implementation stringifies objects, converts primitives to strings and substitutes a success message for empty result text. The serialization issue is in review. Browser schema enforcement remains unresolved. The output stream considers keeping encoded values, changing all values and changing only opted-in values. The readiness stream considers startup-only, per-mutation, batched and host-bootstrap alternatives. [Chromium implementation](https://raw.githubusercontent.com/chromium/chromium/main/third_party/blink/renderer/core/script_tools/model_context.cc) · [Serialization issue](https://github.com/webmachinelearning/webmcp/issues/361) · [Validation issue](https://github.com/webmachinelearning/webmcp/issues/92)

The following source check locates the separate registration arguments, registry snapshot and text-returning handler.

```console
$ rg -n 'tool.exposedTo|controller.signal|Future<String> _invoke|encoded = jsonEncode|_registry.tools|_pending =' lib/src/transport/native_publisher_boundary{,_web}.dart lib/src/transport/webmcp_native_publisher.dart
lib/src/transport/native_publisher_boundary.dart:84:    if (tool.exposedTo != null) 'exposedTo': tool.exposedTo,
lib/src/transport/native_publisher_boundary_web.dart:70:        <String, JSAny?>{'signal': controller.signal}.jsify()! as JSObject;
lib/src/transport/webmcp_native_publisher.dart:209:    for (final WebMcpTool tool in _registry.tools) {
lib/src/transport/webmcp_native_publisher.dart:300:          !_registry.tools.any(
lib/src/transport/webmcp_native_publisher.dart:331:  Future<String> _invoke(
lib/src/transport/webmcp_native_publisher.dart:387:      final String encoded = jsonEncode(normalizedResult);
```

The following check inventories the claimed probe and launch details across the supplied research documents.

```console
$ python3 - <<'PY'
from pathlib import Path
import re
root = Path("wiki/work/0020-webmcp-browser-alignment")
paths = [root / "00-research.md", *sorted((root / "research").glob("*.md"))]
for p in paths:
    t = p.read_text()
    print(p.name, "full_158_build=", bool(re.search(r'158\.\d+\.\d+\.\d+', t)), "flag_argument=", "--enable" in t, "options_probe=", "options_probe" in t)
PY
00-research.md full_158_build= False flag_argument= False options_probe= True
output.md full_158_build= False flag_argument= False options_probe= False
readiness.md full_158_build= False flag_argument= False options_probe= False
registration.md full_158_build= False flag_argument= False options_probe= False
```

## Findings

### F-001 — The preliminary Chrome 158 measurements cannot be reproduced from the cited research

- Severity: IMPORTANT
- Location: `wiki/work/0020-webmcp-browser-alignment/00-research.md:15`, `wiki/work/0020-webmcp-browser-alignment/research/registration.md:11`
- Criterion affected: AC-008 evidence quality. Package conformance is scheduled for a later phase.
- Observation: The parent artifact quotes a discovered list and a counter result. Its subordinate source attributes the first observation to the lead and supplies neither a runnable fixture reference nor a command and captured output. The Chrome documentation establishes the specified option placement, but cannot establish what this local run returned.
- Why it matters: A verifier cannot distinguish the two local observations from independent measurements or identify the launch conditions needed to compare them with the planned package run.

## Recurrence check

- Previous round: none — first round
- Recurring findings: none
- Oscillating: no

## Routing

| Finding | Belongs to phase |
|---|---|
| F-001 | Research |
