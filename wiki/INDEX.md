---
id: index
title: Wiki index
status: active
owner: unassigned
last_verified: 2026-12-11
applies_to: ["**"]
summary: Router for the whole wiki. One line per document, stating when to read it.
---

# Wiki index

Every document in this wiki is reachable from here in one hop. If you add a document, add its line here in the same commit or the lint fails.

## Conventions — read before writing anything

| Document | Read it when |
|---|---|
| [workflow.md](conventions/workflow.md) | Starting any change. Defines the six phases and the gates between them. |
| [naming.md](conventions/naming.md) | Creating any file or frontmatter block. Defines IDs, slugs, numbering, required fields. |
| [validation-rubrics.md](conventions/validation-rubrics.md) | Acting as a validator, or reading a validation report. Defines verdicts, severities, evidence rules. |
| [model-routing.md](conventions/model-routing.md) | Choosing which model runs a phase or a subagent. |
| [parallelism.md](conventions/parallelism.md) | Deciding whether to fan out to multiple subagents, and how to merge their output. |
| [definition-of-done.md](conventions/definition-of-done.md) | Closing a work item. The checklist that must pass before a phase or item is done. |

## Templates — copy, do not improvise

| Document | Read it when |
|---|---|
| [templates/00-research.md](templates/00-research.md) | Writing the research artifact. |
| [templates/01-plan.md](templates/01-plan.md) | Writing the plan. Prose only, no code blocks. |
| [templates/02-criteria.md](templates/02-criteria.md) | Writing acceptance criteria before implementation. |
| [templates/03-tasks.md](templates/03-tasks.md) | Breaking the plan into ordered tasks. |
| [templates/validation-report.md](templates/validation-report.md) | Producing any validation verdict. |
| [templates/STATE.yaml](templates/STATE.yaml) | Creating a new work item folder. |
| [templates/adr.md](templates/adr.md) | Recording an architecture decision. |

## Decisions

| Document | Read it when |
|---|---|
| [adr/README.md](adr/README.md) | Looking for why the project is shaped the way it is, or adding a decision. |
| [adr/0001-use-a-phased-agent-pipeline.md](adr/0001-use-a-phased-agent-pipeline.md) | Questioning why the pipeline has six phases and blind validation. |
| [adr/0002-share-agent-config-between-claude-code-and-cursor.md](adr/0002-share-agent-config-between-claude-code-and-cursor.md) | Questioning where instructions, skills and agents live. |
| [adr/0003-webmcp-detection-first-registry.md](adr/0003-webmcp-detection-first-registry.md) | Questioning the singleton registry, ownership rules, or detection-only browser boundary. |
| [adr/0004-use-semantic-page-boundaries-and-app-observation.md](adr/0004-use-semantic-page-boundaries-and-app-observation.md) | Working on automatic page semantics, navigation evidence, app observation, native publication, or generated domain actions. |
| [adr/0005-async-disposal-in-widget-test-bodies.md](adr/0005-async-disposal-in-widget-test-bodies.md) | Writing widget tests that create and dispose resources requiring async cleanup, especially tests involving WebMcpNativePublisher. |
| [adr/0006-empty-unreleased-keeps-automated-sentence.md](adr/0006-empty-unreleased-keeps-automated-sentence.md) | Questioning why a deploy with no Unreleased bullets still writes the automated patch sentence. |
| [adr/0007-webmcp-browser-alignment.md](adr/0007-webmcp-browser-alignment.md) | Revisiting opt-in native callback values or browser readiness detection. |

## Product knowledge

| Document | Read it when |
|---|---|
| [product/README.md](product/README.md) | Looking for what the product does, its domain rules and its constraints. |
| [product/webmcp-contract.md](product/webmcp-contract.md) | Working on manual tools, declared-field decoding, execution signals, structured agent errors, automatic page semantics, generated domain actions, scope ownership, or native browser publication including origin access, output schemas and readiness. |
| [product/release-pipeline.md](product/release-pipeline.md) | Touching the release or publish workflow, the version bump helper, asking which notes a deploy publishes, or setting up the pub.dev and GitHub prerequisites a release needs. |

## Work items

`work/` holds one folder per change, named `NNNN-kebab-slug`. It is not indexed here; list the directory instead. Read a work item's `STATE.yaml` first — it names the current phase, round and verdict.
