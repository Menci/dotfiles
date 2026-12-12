---
name: reviewing-code-structure
description: Review code structure, directory taxonomy, naming, layering, symmetry, indirection, type ceremony, flag polymorphism, leaky complexity, decision-patching glue, refactor fossils, proxy coupling (doorknob-to-faucet), and speculative defenses across a change or codebase. Use during architecture or design reviews, PR self-reviews, refactoring audits, or structural cleanup passes.
---

# Reviewing Code Structure

Audit design and structural health from the outside in. Read the directory tree, exported symbols, type signatures, and sibling modules before reading function bodies, and judge the result against a clean-room design rather than incremental patches.

The analogies treat the code under review as a bathroom built around a faucet and a doorknob; render them in the user's language.

## Defect classes

### 1. Directory taxonomy and pockets

For a category directory (`hosts/`, `handlers/`, `components/ui/`, `migrations/`), every file must be a peer member of that category at the same abstraction level; for a feature directory (`auth/`, `billing/`, `runtime/`), every file belongs to that subsystem without catch-all pockets.

- **Fix:** `hosts/{http, websocket, http-request}` (fold single-caller helper into `hosts/http`), `components/ui/{Button, Dialog, formatInvoice}`, `handles/{stream, deferred, discover, types}`, or catch-all `types.ts`, `utils.ts`, `helpers.ts`, and single-caller `shared/` files. *The `faucets/` shelf holds the sink faucet, the shower faucet, a wrench that only fits the sink faucet, and a box labeled `misc-faucet-stuff`.*
- **Keep:** Collaborating files inside a cohesive feature directory (`auth/{login, token, session}`), small files preserving required sibling symmetry, or a domain-neutral primitive directory (`base/`). *The `bathroom/` holds a sink, a mirror, and a door—parts of one room, not three kinds of bathroom.*

### 2. Naming precision

Every concept should have one canonical name whose head noun, modifier, and scope prefix match what it is and who owns it.

- **Fix:** Synonyms for one concept (`requestHeaders` vs `httpHeaders`, `errorPayload` vs `errorBody`), inverted head nouns or misplaced modifiers (`exchange` for a capture recorder, `sendRawHttp` when only the response is raw, redundant `sendOutboundHttp`), narrow prefixes on peer-shared types (`ClientError` shared by client and server), generic mechanism words (`plugins`, `manager`, `prepare`), umbrella nouns reused as subtypes, mixed sibling casing, unapproved jargon, or stale pre-rename terms. *Calling the same faucet `tap` on the left wall and `spigot` on the right, labeling it `water-bill`, or calling the doorknob a `bathroom-plugin`.*
- **Keep:** Persisted database schemas, wire formats, or published API identifiers unless a migration is explicitly requested. *Keeping the old room number on the bathroom door because guests still find it by that number.*

### 3. Layering and primitive purity

Lower, transport, primitive, wire, and generic UI modules must stay free of upper-layer vocabulary, types, and framework objects.

- **Fix:** Transport types carrying business fields (`billingTier`, `tenantPlan` inside `http/`), generic UI controls (`components/ui/DataTable`) importing stores/auth/domain models, pure primitives (`Result<T, E>`) coupling lifecycle machinery, raw external wire types carrying app-internal fields, host framework contexts (`Express`, `FastAPI`, `DOM`) inside pure domain modules, framework keys built inside generic auth/storage helpers, or a single-consumer field polluting a shared contract. *The faucet checks today's weather before letting water out.*
- **Keep:** Explicit adapters whose sole responsibility is translating between two adjacent layers. *The mixing valve at the wall whose only job is joining hot and cold pipes to the faucet.*

### 4. Symmetry and co-located peers

Conceptually parallel ends (inbound/outbound, request/response, read/write, sibling protocols, routes, or views) should share one structural shape and live together unless an irreducible domain difference justifies divergence.

- **Fix:** One sibling diverging in middle-layer shape because of a boundary quirk (such as reading an ID from the URL instead of the body), parallel slots mixing error shapes (`head` as `Result<T, E>` while sibling `body` uses `{ kind: 'error' }`), closely coupled sibling variants split across separate directories where edits miss one side, or low-level copy-pasting of identical steps across parallel flows of the same concept. *The cold faucet twists open, the hot faucet pulls open, and the hot faucet's repair manual lives in another room.*
- **Keep:** Genuine domain asymmetries isolated and documented where they originate, and separate flows that only look superficially similar today and are expected to diverge. *The showerhead sits higher than the sink faucet because you stand under it.*

### 5. Unnecessary indirection and zero-caller clutter

Every wrapper, factory, forwarded parameter, helper file, and production export must earn its jump in real production callers.

- **Fix:** `X => X` adapter wrapping (`fetch => fetch`, pass-through middleware) added only to avoid editing an existing helper, zero-variant factories (`createFoo()` called identically across all production callers → constant `foo`), prop-drilling process-static immutable registries or compile-time invariants through multi-layer `Deps`/`Options` chains, single-caller helper or barrel files lacking an independent conceptual boundary, or production test-only files and shallow exports with zero production callers (move to tests, or suffix unavoidable runtime test hooks `ForTesting`). *Screwing a second faucet onto the first just to attach an aerator, building a separate cabinet for one spare doorknob screw, or keeping a cardboard faucet on the sink solely for staging photos.*
- **Keep:** Dependency injection for request-scoped, runtime, or external dependencies (`db`, `env`, `clock`, `fetcher`); boundaries isolating external dependencies, platform targets, or multiple runtime implementations; and small files owning a distinct primitive or conceptual boundary (`result.ts`, a standalone schema). *Installing a shutoff valve between the city main and the faucet so either side can be swapped independently.*

### 6. Type and interface ceremony

Types should clarify contracts rather than intercept Go-to-Definition with self-referential wrappers, repetitive ladders, or escalating type-system workarounds.

- **Fix:** Redundant return `interface` chains (`AppServices → ModuleHandlers → HandlerType`) mirroring internal `const x = f(y)` composition where the language and toolchain support inference, repetitive intersection ladders (`*Base*Item*Request`), single-implementation interfaces where no second implementation exists, business modules duplicating library type-level machinery, inheritance-wrapping pure algebraic primitives (`SuccessResponse extends Ok<T>`), or escalating unsafe casts (`as unknown as`, type erasure) masking a broken contract. *To see how the faucet shuts off the water, the repair manual sends you through four "See another manual, page X" cross-references without ever drawing the valve.*
- **Keep:** Explicit signatures required by the language or toolchain (Rust, Go, C#, `isolatedDeclarations`), public package boundaries, cycle-breaking points, multi-implementation contracts, or complex types where inference degrades compiler speed, diagnostics, or forces repeated `typeof` noise. *The stamped plumbing diagram at the main riser required by building code.*

### 7. Flag-driven polymorphism

Do not hide distinct responsibilities or varying static contracts behind `mode` enums and boolean switches.

- **Fix:** One handler or factory switching across unrelated behaviors via `mode` or booleans (`responseMode: 'stream' | 'json' | 'bytes'`, `includeBillingCheck`), especially when a factory option mutates static input/output contracts → inspect the data's intrinsic runtime shape or split into fixed-contract atomic units. *One wall dial switching between `mode = faucet | flush | lock-door`.*
- **Keep:** Parameterized factories whose input/output contract stays static while configuration values vary (such as an allowlist or codec). *One faucet handle blending hot and cold through the same spout.*

### 8. Leaky complexity

Seal internal optimization and lifecycle machinery inside the owning module so callers stay simple.

- **Fix:** An internal optimization or lifecycle mechanism forcing extra generic parameters, custom cancel tokens, or cooperative hooks onto every caller → seal the complexity inside the owning module (fast-path scanner inside a parser, zero-copy buffer slicing inside a decoder, internal cancel tree inside a runtime). *Crawling under the sink to open and close the shutoff valve every time you wash your hands.*
- **Keep:** Non-trivial internal algorithms or fast paths whose complexity is completely invisible across the module's public boundary. *A thermostatic cartridge sealed inside the faucet body where hands never deal with it.*

### 9. Decision-patching glue

Code should express a domain decision directly rather than merely patching over the clash between two earlier decisions.

- **Fix:** Glue written solely to reconcile decision A against decision B (a cleanup step whose only job is stripping an unused field, unpacking an `Err` back into an `Ok` to pass a translator, abusing an extension mechanism meant for private fields to shuttle common keys, or multi-hop adapters reconciling mismatched abstractions) → revisit and overturn the conflicting upstream premise until the glue disappears. *Bolting a deflector plate to the wall to bounce water back into the sink because the faucet was mounted crooked.*
- **Keep:** Explicit boundary adapters translating between genuinely different external protocols or third-party systems you do not own. *A standard adapter elbow joining metric indoor piping to an imperial city connection.*

### 10. Refactor fossils

Finish paradigm shifts cleanly; do not carry obsolete detours into the new architecture.

- **Fix:** Transitional boundary layers whose reason vanished, obsolete cycle-breaking barrels after cycles are gone, dead configuration options, runtime recompilation of static descriptors, or un-decomposed legacy monoliths left over after a migration. *Routing the new pipe three meters around an empty patch of floor where a demolished bathtub used to sit.*
- **Keep:** A deliberate transition layer explicitly tied to an active, time-bounded migration schedule. *Temporary bypass piping left in place only while the replacement line is being installed.*

### 11. Proxy coupling ("doorknob-to-faucet")

When module B did not explicitly expose information or an operation in its contract, module A must not decide, infer, or trigger Y by inspecting or poking an unrelated property, sentinel, or side effect X—whether coincidental or guaranteed by B's current implementation.

- **Fix (proxy predicates):** Enabling `store: true` or remote compaction because a URL contains `azure-api`, gating model discovery on token source (config file vs command), gating image generation on an auth header, toggling `max_completion_tokens` vs `temperature` under a `thinking` boolean, or inferring error origin / streaming / draft status from unrelated metadata (`requestStartedAt !== undefined`, `events.length > 0`, `attempts.at(-1)`, `protocol !== 'ws'`, `updatedAt !== null`).
- **Fix (sentinels, probing, and covert triggers):** Encoding states in `id === ''`, `url.startsWith('/')`, or `status: 499` inside an HTTP response; deducing mid-body failure from `transport && status in 200..299`; probing undeclared `'status' in value`; guessing secrecy from header names; sniffing `isAbortError(err)` or exception class names before checking `signal.aborted`; omitting or forging a fact field to steer caller behavior; pushing a barrier `Promise` into a telemetry sink to delay flushing; disguising auth errors as domain responses to trigger a decoder; bumping a dummy reset counter or mutating an unrelated business prop for an unexposed UI reset; or peeking at a mutable field before a later step overwrites it.
- **Provenance of regression tests:** When a regression test locks in apparent proxy coupling, excavate its provenance (git history, PR, issue, or session transcript) before changing it: remove accidental internal lock-in from prior implementation passes, and treat intentional decisions or externally depended-on behavior as compatibility decisions.
- *Fix analogy:* *Wiring the faucet to turn on when you twist the doorknob and adjusting temperature by the door's swing angle—then framing "Inspection #42: never disconnect doorknob from faucet" without checking who wired it.*
- **Keep:** Explicit contract fields, capability metadata, authoritative signals, idiomatic framework identity keys (React/Vue `key={entityId}`), and explicit boundary workarounds for third-party services or external packages outside your control (isolated at the integration boundary with rationale and a reference link). *A brass adapter on the city water main because the municipal pipe arrived oval-shaped, with the city spec taped beside it.*

### 12. Speculative defenses and unused distinctions

Every defense, isolation layer, representation constraint, or error discriminant must serve a concrete reachable production caller or real caller branch.

- **Fix:** Speculative guards, lifecycle state machines, isolation wrappers, literalist representations (raw bytes everywhere when structured forms suffice), error tags no caller branches on, or fake universal error structs forced across heterogeneous external protocols → trace actual production callers first and delete machinery without a proven reachable need. *Installing a floor drain in the bathroom ceiling.*
- **Keep:** Boundary validation for untrusted external inputs, distinct error variants with concrete different caller handling, and shared error envelopes owned by a single API (such as RFC 9457 `ProblemDetails`). *Putting a real lock on the bathroom door.*

## Workflow

1. **Map before reading lines:** Inspect the directory tree, exported symbols, public types/signatures, and cross-module dependencies across the review scope before reading implementations.
2. **Sweep systematically:** Apply the twelve classes above with [references/sweep.md](references/sweep.md).
3. **Generalize every hit within scope:** Whenever one instance of a defect class appears, sweep the active working scope (the change scope during a PR or branch review, or the audited area during a codebase audit) for every sibling instance without expanding into unrelated baseline debt.
4. **Scale delegation by structure:**
   - Small or single-module scope (~10 files or fewer): review directly without subagents.
   - Multi-module or large scope: perform one holistic map pass first, then partition further work by cohesive subsystem or by cross-cutting defect sweep.
5. **Enforce evidence and zero quota:** Prove every finding against real callers, imports, or contracts. Report zero findings when none exist; never pad to a fixed count.
6. **Separate cleanup from decisions and report with analogies:** Separate behavior-preserving refactors from changes that alter observable behavior, persisted schemas, or external contracts. When invoked under `$cleanup`, apply only behavior-preserving fixes that maintain or reduce complexity, and report behavior or contract changes as decisions. Summarize findings with one line per hit category using its bathroom analogy rendered in the user's language: `Category (analogy): N found / fixed`.
