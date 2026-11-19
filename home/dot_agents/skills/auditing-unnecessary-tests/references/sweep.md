# Mechanical Sweep

Search the whole test tree in the repository's own syntax, including its assertion helpers that wrap the framework's. The patterns are Vitest/Jest examples.

| Search for | Counts as |
|---|---|
| Negative property, item, header, or call assertions; null/undefined expectations (`not.toHaveProperty`, `toBeUndefined()`, `not.toContain`, `not.toHaveBeenCalled`) | Impossible absence |
| Messages in throw, reject, and error expectations; matches on rendered copy, logs, generated code, or docs; source-text reads (`toThrow('...')`, `message: '...'`, `toContain('...')`, `getByText('...')`, `spyOn(console)`, `readFileSync`, `?raw`) | Content pinning |
| Expectations copied from production constants, tables, locales, or defaults | Restated constants |
| Spy histories, sequence or length assertions, selectors, class names, computed styles, snapshots (`toHaveBeenCalledTimes`, `calls.length`, `classList`, `getComputedStyle`) | Incidental pinning |
| Parameterized tables, test-generating loops, one rejection per field (`it.each`) | Same-branch duplicates |

## Cross-layer duplicates

Map which module owns each behavior, then search the whole repository for other tests asserting the same outcome.

- Conversions through an intermediate form keep one witness per reader behavior and one per writer behavior; a pair test stays only when the result depends on both ends.
- A module composing lower modules drops its copies of their tests unless the copy is the only proof of the wiring.
- Shared logic, such as guards, middleware, parsers, and retry policies, is tested at its owner; each consumer keeps only its own branches.
- A contract test run against several implementations replaces per-implementation cases only for the branches it reaches.
