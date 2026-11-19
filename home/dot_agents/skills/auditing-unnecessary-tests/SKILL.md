---
name: auditing-unnecessary-tests
description: Audit a test suite and delete cases that protect no behavior while keeping one witness per behavior. Use when asked to prune, deduplicate, or substantially shrink tests without changing production code.
---

# Auditing Unnecessary Tests

Shrink a test suite while keeping every test that is the only witness of a behavior. Production code is out of scope.

## Before deleting anything

- Read the repository's instructions and CI, and follow their constraints on which files may change and how tests run.
- Record baseline counts as declaration sites and as cases the runner expands, plus any tests already failing.

## Categories

Every deletion counts under exactly one category. A test is never deleted for being slow, old, or failing; a failing test is a finding to report. The analogies treat the code under test as a tomato-and-egg stir-fry; render them in the user's language.

### Impossible absence

Asserts something is absent although no reasonable code path produces it.

- Delete: *The tomato-and-egg stir-fry must not contain Dongpo pork.*
- Keep: a reasonable path produces it. *The guest ordered no scallions, and the cook garnishes every dish with them.*

### Content pinning

Asserts the wording of copy, error or log messages, generated code, documentation, or source text.

- Delete: *The dish's name must contain "tomato", "stir-fry", and "egg".*
- Keep: the content targets a parser or receiver with a known special case; assert only what it reads. *The delivery robot reads the `$` on the receipt to price the dish.*

### Restated constants

Echoes a literal, configuration table, default, or type shape back from its definition.

- Delete: *The recipe calls for two eggs, so the recipe must say two eggs.*

### Incidental pinning

Pins markup, styles, internal call counts or order, or query shape.

- Delete: *The tomato must have five sepals on top, and the egg must sit at the right edge of the plate.*
- Keep: the detail is the behavior. *The oil must be heated before the egg goes in, or the egg sticks.*

### Harness and third-party behavior

Tests mocks, fixtures, helpers, or a library.

- Delete: *Oil must explode when it meets water, and the supermarket's eggs must have yolks.*
- Keep one: our code relies on third-party behavior that is undocumented or known to have broken. *The recipe needs separable whites and yolks, and the supermarket once switched to liquid egg.*

### Same-branch duplicates

Reaches the same production branch with the same outcome as another case.

- Delete, rejected inputs: *After a tire used as the tomato yields no stir-fry, also trying soil, a dinosaur horn, and bedrock.*
- Delete, accepted inputs: *After a 50 mm egg makes the dish, also building 51 mm and 49 mm eggs.*
- Delete, slots behind one shared check: *After a tire is rejected as the tomato, rejecting it for the same reason as the egg and the scallion.*
- Keep one per branch: *A tire (not food), a cucumber (not in this dish), and an unripe tomato (not fit for this dish) are each rejected.*

### Cross-layer duplicates

Repeats a behavior already witnessed at the layer that owns it.

- Delete: *After the kitchen confirms the dish contains tomato, the waiter and the cashier each confirm it again.*
- Keep: the case is the only proof of the wiring, or one contract test runs against every implementation. *The meal-kit stir-fry and the small-wok stir-fry must both taste like tomato-and-egg stir-fry.*

## Look closer before deleting

These areas more often hold the only witness of a behavior; read the production code before deciding.

- A comment, commit, or issue link naming the bug a test was written for.
- Error propagation, authentication, authorization, and redaction.
- Concurrency, cancellation, and newer work superseding older work.
- Data migrations and data integrity.

## Workflow

1. Map which module owns each behavior.
2. Run the sweep in [references/sweep.md](references/sweep.md) over the whole test tree, and decide every hit against the production branch it reaches.
3. For a suite too large for one pass, split it as in [references/delegation.md](references/delegation.md).
4. After the final edit, run, typecheck, and lint every modified test file, then delete test helpers left without callers.
5. Report before and after counts, then one line per category: `Category (analogy): N removed`.

## Merging the mainline

Tests we deleted stay deleted even if the mainline edited them; tests it added for new behavior go through the same categories; survivors adopt its API changes.

## Pitfalls

- Confirm a search pattern hits a known case before trusting a zero result.
- A surviving test that fails only in CI may come from toolchain drift, such as a floating runtime version. Reproduce it on a clean mainline before blaming the audit.
