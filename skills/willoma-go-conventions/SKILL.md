---
name: willoma-go-conventions
description: Go repository conventions across my Go repositories — Ginkgo spec naming grammar, Gomega assertion policy, alphabetical declaration order, and golangci-lint workflow and template. Use when writing, reviewing, or testing Go code, adding or renaming Ginkgo specs, ordering declarations, or configuring golangci-lint.
---

# Go repository conventions

Go conventions shared across my Go repositories. General collaboration rules live in the global `AGENTS.md`.

## Skill conflicts

If this skill conflicts with another Go/Ginkgo/Gomega skill (`assertions`, `matchers`, `writing-specs`, `tables-and-dynamic-specs`, `golang-lint`, `golang-how-to`), this skill wins. Do not add skill references to the global `AGENTS.md`.

## Testing

Specs use **Ginkgo** containers and **Gomega** matchers; run the project's test command (e.g. `make test`). For general spec structure see `writing-specs`; for tables see `tables-and-dynamic-specs`.

### Spec names must form sentences

Ginkgo space-joins container and leaf text; failure output puts `[It]` before the leaf (read as "it"). Write node texts so the line reads as a sentence:

- **`Describe`** — a clause: gerund ("Loading the configuration") or preposition ("In the CLI surface"); never a bare identifier.
- **`Context` / `DescribeTable`** — a `when`/`for` clause ("when the config file is malformed").
- **`It` / `Entry`** — a bare verb phrase ("rejects a scalar"); must add a predicate, never just repeat the argument; never starts with `when`/`for`.

```go
var _ = Describe("Loading a config directory", func() {
	Context("when the config file is missing", func() {
		It("fails, naming the missing file", ...)
	})
	DescribeTable("when a reserved name is given as a default",
		func(name string) { ... },
		Entry("rejects 'type'", "type"),
	)
})
```

This renders `Loading a config directory when the config file is missing [It] fails, naming the missing file` — read as "Loading a config directory, when the config file is missing, it fails, naming the missing file".

For `DescribeTable`, entries name what the shared body does for that case: name the result when the outcome varies ("returns true for a newer config version"), the violation when uniform ("rejects a non-string key").

### Assertions

Use `assertions` for assertion mechanics (multi-return idiom, `.Error()`, `GinkgoHelper()`) and `matchers` for matcher choice.

Project policy:

- State a minimum Gomega version (v1.17.0 or newer) if relying on `.Error()`.
- `Equal` is type-strict: prefer `BeEquivalentTo` when actual and expected differ only incidentally in type (e.g. `[]byte` vs `string`). This overrides generic guidance against `BeEquivalentTo`.
- Helpers own repeated boilerplate assertions; specs assert only what varies.
- Assert error types/fields where a type exists; message substrings only for untyped errors or process boundaries (stderr).
- Build subprocess env with `GinkgoT().Setenv` plus `os.Environ()`, never `append(os.Environ(), "X=y")`: a duplicate leaves exec using the last entry while scanners see the first (inherited) value.

## Alphabetical order for unordered declarations

Sort alphabetically when declaration order carries no meaning: const/var blocks, enum values, switch cases (`default` last), map keys, and sibling functions/methods within a group.

Keep semantic order as is: display, init/priority, validation, config/schema fields, scenario-grouped test tables, concept-grouped cases. When in doubt, group by purpose and sort within each group.

## Linting and formatting

- Lint with golangci-lint (v2 `.golangci.yml`); format with `golangci-lint fmt` (gofumpt + gci).
- Project commands may be available as: `make check` (format, lint, test), `make lint` (`golangci-lint run` plus a TODO/FIXME/BUG grep in non-Go files), `make lint-fix` (`golangci-lint run --fix`), `make fmt` (`golangci-lint fmt`).
- `commit-push-open-pr` runs no check; run lint and tests before invoking it, or rely on CI.
- For linter selection, nolint directives, and output, see `golang-lint`.
- Template: copy `assets/golangci.yml` from this skill's directory to `.golangci.yml`; adjust the `ireturn` allow list and `gci` localmodule section. This template wins over `golang-lint`'s generic `.golangci.yml`. Tested with v2.13.0+: `wsl_v5` replaced `wsl` (v2.2.0); `clickhouselint` added (v2.12.0); `gomodguard_v2` replaced `gomodguard` (v2.12.0); `exhaustruct_v5` replaced `exhaustruct` (v2.13.0).
