---
name: cleanup
description: Run one explicitly requested cleanup cycle over a change through separate comment, structure, defensive-design, and test reviews, without changing observable behavior, increasing complexity, or touching unrelated baseline debt.
---

# Cleanup

Run this skill only when the user explicitly invokes `$cleanup`. One invocation performs exactly one cleanup cycle over the current frozen scope. Edits made during the cycle do not invoke this skill again and do not start another cycle automatically.

Clean the final design introduced by a change without changing its observable behavior. Review four categories separately: **comments**, **structure**, **defensive design**, and **tests**. Run a holistic cross-file map pass for structure, and pack per-ID reviews into measured attention-budget batches. Batching controls scheduling, not coverage or causal scope.

## Freeze the causal scope

Resolve the integration base and freeze the original branch diff before editing. Use a caller-supplied frozen scope unchanged. Include dirty work only when requested or clearly part of the same task; preserve other dirty work.

Keep these boundaries distinct:

- **Finding roots:** original diff hunks and the symbols, flows, contracts, comments, tests, and decisions they change.
- **Read context:** unrestricted whole-file, caller, test, documentation, and history evidence needed to understand a root.
- **Repair closure:** declarations, consumers, tests, docs, config, and protocols that must change to complete an eligible fix.

Reading context does not create roots. Editing repair closure does not make the whole edited file a root.

## Inventory units and form batches

Build exhaustive inventories before dispatch. Give each unit a stable ID, `path:line`, complete logical content, and `scope_origin`. Keep original roots frozen and add repair-created units without deriving new roots from the whole latest diff.

### Comments

One logical comment block is one unit. Inventory every block that contains an added or modified line, directly documents a changed declaration or flow, or may have become stale because a root changed its referent or contract. Include inline, doc, configuration, and test comments; inventory the entire logical block when one line changes.

From deleted hunk lines, record changed identifiers, numbers, times, versions, string/config values, paths, named modes, and behaviors. Cross-check these deleted referents against the comment inventory.

### Structure

Build two complementary inventories: (1) a **cross-file map** of in-scope directories, exported surfaces, type/interface chains, cross-module imports, and sibling peer groups; and (2) **in-file units** for changed production functions, classes, interfaces, types, constant groups, exports, and cohesive control-flow decisions. Keep independently judgeable units distinguishable within a batch, and record relevant callers, consumers, and contracts.

### Defensive design

Inventory in-scope production defenses, including:

- `??`, `?.`, fallback `||`, default parameters, optional fields and returns;
- guard-style branches, capability checks, repeated validation, assertions, and error conversion;
- catches that swallow errors, empty/default success responses, retries, and recovery paths;
- compatibility shims, speculative handling of impossible states, and duplicated boundary normalization.

Exclude ordinary boolean expressions and business branches that do not defend against absence, invalidity, failure, or unavailable capabilities. Throwing guards and assertions remain reviewable defenses: their necessity and placement still need evidence.

### Tests

Inventory added or modified test cases, parameterized tables or rows, assertions, and test helpers or fixtures, plus unchanged tests whose target behavior or branch changed in a root. Record the production branch and owning module each unit reaches and any other tests witnessing the same behavior.

### Batching

Partition reviews by measured workload rather than one batch per file:

- **Cross-file structure map pass:** Run when the frozen change spans multiple files, adds/moves/deletes files, or alters directory layout, export surfaces, or cross-module boundaries (skip on single-file internal-only edits). Never slice cross-file architecture by single file: assign the whole frozen scope's map to 1 reviewer for single-package or small-to-medium changes; split only large multi-package changes into 2–4 cohesive subsystem or package maps.
- **Per-ID unit batches (comments, local structure, defensive design, tests):** Group units from adjacent small files in the same module or directory into one batch, and split large files at logical section boundaries, keeping complete comment blocks, functions, and test cases intact.
- **Target attention budget:** Aim for **8–15 units** (or roughly **200–350 lines** of inventoried content) per batch; tighten to **5–8 units** for high-density logic (state machines, concurrency, cancellation, or tricky defensive branches).
- **Small and empty categories:** Keep any category whose entire inventory fits in one budget as a single batch; skip categories with 0 units.
- Record each batch's category, covered files/sections, unit count, and exact unit IDs.

## Dispatch separate category reviews

Use read-only subagents with the current agent's model unless applicable instructions specify otherwise. Every prompt must include the frozen roots, accepted repair hunks, assigned batch and IDs (or map scope), final-design overview, relevant inventory context, unrestricted read-context permission, and the causal-scope rule. State whether further delegation is allowed and its maximum recursion depth.

Keep category assessments separate:

- **Comments:** two independent reviews per comment batch, one for semantic necessity/final-state prose and one for concrete claims and referent provenance.
- **Structure:** one cross-file map review per subsystem map (when applicable) plus one unit review per local-structure batch, applying `$reviewing-code-structure` (classes 1–11) within `$cleanup`'s zero-observable-behavior-change constraint.
- **Defensive design:** a dedicated defensive-design review for each defensive batch, owning defensive guards, fallbacks, catches, assertions, and class 12 (speculative defenses and unused distinctions) so it does not duplicate structure batches.
- **Tests:** a dedicated test review for each test batch using `$auditing-unnecessary-tests`.

A reviewer may examine callers or contracts outside its batch when needed, but every finding must identify an assigned unit (or in-scope map surface) as `scope_origin`. Batching never authorizes unrelated findings in shared files. Dispatch in waves when concurrency is limited.

The primary agent independently reads every comment block and reconciles its two reviews.

## Require per-unit coverage

Require one coverage record per assigned ID across every unit batch, even when a reviewer handles multiple files in one batch. Each record needs location, verdict, and concrete evidence. Comment records also need purpose, clause-level reasoning, and provenance for concrete claims. Structure and defensive-design records need relevant caller/contract evidence; defensive-design records must explain the defended state and intended failure behavior. Test records need the production branch and owning module reached, the witness status, and the `$auditing-unnecessary-tests` category for any deletion or trim. For each cross-file structure map pass, require explicit coverage of every assigned directory, export surface, and sibling peer group, and sweep the full frozen scope for sibling instances whenever a structural defect pattern hits.

Each finding needs `location`, `issue`, a concrete `fix`, `scope_origin`, and `causal_evidence`. Require an exact coverage summary for every unit batch: `reviewed = assigned`, with no missing, duplicated, or unassigned IDs. Finding-only responses, including an empty findings list, do not prove coverage. Repair incomplete responses before counting a round.

## Validate causal scope

Accept a finding only when it was introduced or materially worsened by an original root, concerns unchanged code made dead/inconsistent/redundant/stale/reachable/invalid by a root, or was introduced by an accepted repair.

Apply the counterfactual test: mentally revert the originating unit. If the same failure mode, severity, reachability, and materially identical repair remain, the issue is baseline debt. Adjacency and shared files are not causal evidence. Discard ordinary out-of-scope observations without editing or reporting them as skipped findings.

## Audit comments as final-state prose

Audit every clause independently:

1. **Necessity:** What non-obvious decision, invariant, constraint, or evidence disappears if it is removed?
2. **Final-state wording:** Does it describe the current design without needing the diff or replaced implementation?
3. **Claim verification:** Does every symbol, literal, threshold, version, named mode, behavior, and causal claim have a current owner or durable permalink?
4. **Durability and locality:** Is each concrete detail necessary here and tied to its authority? Prefer owning constants/config over duplicated literals.
5. **Concision and voice:** Can the value be stated more briefly in author or passive voice?

Presume a referent stale when it appears only in deleted lines/history or names a removed concept; retain it only with independent current evidence. Apply the clean-room test: would an author implementing the final design from scratch need this exact clause?

Remove obvious restatements, unsupported claims, temporary/uncommitted citations, user/agent voice, and unnecessary historical prose. Prefer positive invariant wording stating what must or only holds and why over negative `don't`/`not` laundry lists. Wording such as `instead of`, `rather than`, `no longer`, `now`, and exact prior values signals history requiring scrutiny. A rejected alternative belongs only when it remains a plausible current choice or footgun and its rejection records a durable decision.

## Review structure

Apply `$reviewing-code-structure` (classes 1–11) and its `references/sweep.md` across both the cross-file map pass and local-structure batches, leaving class 12 (speculative defenses, guards, fallbacks, catches, and proof-of-existence checks) to the defensive-design review.

Apply fixes that preserve observable behavior and keep or reduce complexity; report findings that require observable behavior, persisted-schema, or external-contract changes as decisions rather than applying them. Judge the coherent final architecture and complete repair closure, not the number of changed lines.

## Challenge defensive design

Trace actual callers, assignments, parsing boundaries, and error contracts. Types and hypothetical future callers alone do not prove a defense necessary; require a concrete reachable production path, and prefer authoritative state or signals over exception-name sniffing or side-channel metadata.

Distinguish data the codebase controls from data it does not. Contracts between the codebase's own components can be tightened, and violations should fail. For data the codebase does not control, declared types and documentation do not prove what actually arrives: establish the data actually encountered before removing tolerance for it or rejecting it.

| Verdict | Evidence | Action |
|---|---|---|
| Necessary | A concrete valid absence/failure path with domain-correct handling | Keep at the appropriate boundary |
| Should propagate | Absence/failure violates an invariant or recovery hides the error | Remove masking; propagate, throw, or assert |
| Unreachable or redundant | Actual callers guarantee the value/state or an owning boundary already validates it | Tighten the contract and remove duplicate handling |
| Wrong recovery | Failure is real but the default, retry, or conversion misrepresents it | Use domain-correct handling or propagate |
| Speculative | No supported input, caller, or current requirement needs it | Remove the defense and its unnecessary machinery |

Normalize external input once at its owning boundary. Challenge `Map.get`, `.find()`, optional returns, and catches until concrete valid absence/recovery semantics are established. Preserve the original error or its cause chain. Retain top-level error handling and domain defaults when their semantics genuinely require them. Do not add compatibility handling for old data without an explicit requirement.

## Audit tests

Apply `$auditing-unnecessary-tests` and its `references/sweep.md` patterns to in-scope tests. Map each test case, table row, or assertion to the production branch and owning module it reaches, using the full repository and test suite as read context to identify existing witnesses while keeping unrelated pre-existing tests out of deletion scope.

Delete or trim in-scope tests and assertions under the `$auditing-unnecessary-tests` categories (impossible absence, content pinning, restated constants, incidental pinning, harness and third-party behavior, same-branch duplicates, and cross-layer duplicates) while keeping one witness per behavior and honoring its look-closer protections. When an in-scope test duplicates an existing witness on the same branch or at the owning layer, remove the redundant in-scope test. Delete in-scope test helpers, fixtures, or mocks left without callers.

## Repair without increasing complexity

A cleanup fix must not change observable behavior for any input that previously succeeded: no new errors or rejections, and no changed results or output formats. A fix that needs such a change is a behavior decision; report it with the affected inputs and evidence instead of applying it.

A cleanup fix must not introduce higher complexity. Assess the full repair closure: control-flow branches and states, indirection, abstraction layers, dependencies, duplicated contracts, and the reasoning required to follow the behavior. Fewer lines alone do not prove simpler design.

Prefer removing unnecessary machinery, tightening contracts, consolidating boundary ownership, and simplifying flows. Do not replace a small defect with a new framework, generic wrapper, configuration mode, fallback chain, or speculative abstraction. If a proposed fix increases complexity, redesign it into a simpler or equally simple solution before applying it. A genuine correctness/product requirement needing more complexity belongs to separately authorized work; report that decision without applying it as cleanup or claiming zero-finding convergence while it remains unresolved.

Apply every validated eligible cleanup fix with its necessary closure. Verify the resulting diff and repair closure, but do not inventory the repairs as a new cleanup scope or begin another review cycle. A later cycle requires another explicit `$cleanup` invocation from the user.

## Complete and report the cycle

Complete the cycle after the cross-file structure map pass covers every assigned surface, the original unit inventory has exact per-ID coverage, separate category reviews (including two complete comment reviews per comment batch) and primary-agent reconciliation finish, eligible fixes are applied, and every accepted repair is verified to preserve or reduce complexity.

Report map-pass scope, batch granularity, counts by category, reviewer count, fixes/files, structural findings by `$reviewing-code-structure` category with bathroom analogies rendered in the user's language, removed tests by `$auditing-unnecessary-tests` category with analogies, verification, demonstrably wrong rejected findings, and excluded dirty work. List every observable behavior change separately with the affected inputs, before and after behavior, and evidence; state "no observable behavior change" only when that holds. Omit ordinary baseline debt.

This skill does not commit or run tests unless the caller requests those actions.
