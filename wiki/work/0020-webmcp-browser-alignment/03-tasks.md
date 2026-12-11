# Tasks: Align native publication with current WebMCP browsers

## Legend

Groups run serially. Each implementer writes the tests for its changes. Shared files have one active owner at a time. Each group finishes its focused tests before handing ownership to the next.

## Groups

| # | Task | Satisfies | Exclusive files besides the shared files below | Done when |
|---|---|---|---|---|
| A | Implement registration options and event target selection and teardown. | AC-001, AC-002 | None | Browser argument, event matrix and cancellation checks pass. |
| B | Add schema descriptors, copy through actions and page wrappers, and convert only opted-in callback values. | AC-003, AC-004, AC-005, AC-009 | lib/src/webmcp_tool.dart, lib/src/widgets/webmcp_action.dart, lib/src/page/webmcp_page.dart, lib/src/transport/native_publisher_boundary.dart, test/registry_test.dart, test/widget_layer_test.dart, test/page/webmcp_page_test.dart | Descriptor, wrapper, callback and error regression checks pass. |
| C | Add optional internal readiness capability and bind bounded queue signals to the browser. | AC-006, AC-007 | lib/src/transport/native_publisher_readiness.dart (new), lib/src/transport/webmcp_native_publisher.dart | Queue and browser hook tests pass with supported and unsupported boundaries. |
| D | Parent runs the full suite, separate Chrome suite and real-browser probes and records commands and outputs. | AC-001 through AC-009 | Conformance evidence and any required harness updates under spikes/native-publisher | Versioned observations identify harness, package coverage, invocation and cleanup. |
| E | Documentation keeper updates the public and product contract and records the release note and decision. | AC-010 | README.md, CHANGELOG.md, wiki/product/webmcp-contract.md and the decision record and its index entry | Documentation is available for independent review and wiki lint passes. |
| F | Independent implementation reviewer verifies the complete diff and documentation after groups D and E. | AC-001 through AC-010 | The numbered implementation review report | The report has a verdict and evidence for each criterion. |

## Serialised files

| File | Exclusive ownership in sequence |
|---|---|
| lib/src/transport/native_publisher_boundary_web.dart | A, then B, then C |
| test/transport_web_browser_test.dart | A, then B, then C |
| test/native_publisher_test.dart | A, then B, then C |

## Test tasks

| Owner | Covers | Positive case | Negative case |
|---|---|---|---|
| A | AC-001, AC-002 | Observe explicit exposure, lifetime abort, both event kinds and mixed targets | Missing and empty options, ignored wrong target and no delivery after teardown |
| B | AC-003, AC-004 | Inspect all descriptor paths and native empty/nonempty schema members | Absent schema omitted, outer mutation blocked |
| B | AC-005, AC-009 | Inspect exact native types and encoded schema-less callback text | Rejected inputs and unsafe, oversized and failing results preserve bounded errors |
| C | AC-006, AC-007 | Capture startup and live promises, receiver, completion and ordered removal | Late mutation, in-flight execution, failing registration and unavailable or throwing hook |
| D | AC-008, AC-009 | Versioned real-browser discovery and invocation, full and Chrome suites | Cross-origin default and empty tools undiscoverable, released registrations absent |
| E | AC-010 | Match documentation to implemented options and compatibility tests | Inspect for unsupported string or early-discovery guarantees |
