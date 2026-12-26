# Go repository agent instructions

Go-specific conventions shared across my Go repositories. General
collaboration rules live in `~/.agents/PERSONAL.md`; project specifics
(issue tracker, check command) live in the repository's own `AGENTS.md`.

## Testing

Specs use **Ginkgo** containers and **Gomega** matchers; run the project's
test command (e.g. `make test`).

### Spec names must form sentences

Ginkgo space-joins the container chain and leaf text into the spec's full
name; failure output inserts the leaf marker `[It]` before the leaf text —
reading as the word "it". Write node texts so the rendered line reads as an
English sentence:

- **`Describe`** (the domain under test) — a clause: gerund
  (`"Loading the configuration"`) or preposition (`"In the CLI surface"`);
  **never a bare identifier** (`"LoadFrom"`, `"Dir"`).
- **`Context` / `DescribeTable`** (the circumstance) — a `when`/`for` clause
  (`"when the config file is malformed"`, `"for the remote key"`).
- **`It` / `Entry`** (the predicate) — a bare verb phrase
  (`"rejects a scalar"`, `"returns ErrNoConfigDir"`); **must add a predicate;
  never just repeat the argument as the whole text**; **never starts with
  `when`/`for`**.

```go
var _ = Describe("Loading a config directory", func() {
	Context("when the config file is missing", func() {
		It("fails, naming the missing file", ...)
	})

	DescribeTable("when a reserved name is given as a default",
		func(name string) { ... },
		Entry("rejects 'type'", "type"),
		Entry("rejects 'when'", "when"),
	)
})
```

Renders (failure output, space-joined with `[It]`) as:

```
Loading a config directory when the config file is missing [It] fails, naming the missing file
Loading a config directory when a reserved name is given as a default [It] rejects 'type'
```

Reads (with implied commas, `[It]` as "it") as:

```
Loading a config directory, when the config file is missing, it fails, naming the missing file
Loading a config directory, when a reserved name is given as a default, it rejects 'type'
```

A `DescribeTable`'s entries are predicates, so they name what the shared body
does for that case. When the *outcome* varies per entry, name the result
(`"returns true for a newer config version"`); when it is uniform, name the
violation (`"rejects a non-string key"`).

### Assertion style

- Inline the producing call into `Expect(...)` when you expect all trailing
  return values to be nil/zero (Gomega implicitly requires that; you cannot
  know the values before calling).
- To assert a trailing error, use `Expect(f()).Error().To(...)` (Gomega
  >= v1.17.0). `.Error().To(HaveOccurred())` still requires the other return
  values to be zero-valued when the error is non-nil; `.Error().NotTo(HaveOccurred())`
  does not. Otherwise assign the return values and assert them separately.
  State a minimum Gomega version if relying on `.Error()`.
- Helpers own repeated boilerplate assertions, specs own case-specific
  ones: helpers assert internally via `GinkgoHelper()`; the spec asserts
  only what varies.
- Assert error *types and fields* where a type exists; keep message
  substrings only where the error is untyped or crosses the process boundary
  (stderr).
- `Equal` is type-strict: prefer `BeEquivalentTo` when actual and
  expected differ only incidentally in type (e.g. a `[]byte` buffer vs a
  `string` literal).
- Build subprocess env via `GinkgoT().Setenv` plus plain `os.Environ()`,
  never `append(os.Environ(), "X=y")` — appending leaves a duplicate entry
  when the CI runner already exports `X`: exec resolves the *last* entry,
  but anything scanning `cmd.Env` sees the *first* (inherited) value.

## Linting and formatting

- Lint with golangci-lint (v2 config in `.golangci.yml`); format with
  `golangci-lint fmt` (gofumpt + gci, configured in `.golangci.yml`).
- Run the project's check/lint/format commands; they may be available through
  those make targets: `make check` (format, lint, test), `make lint`
  (`golangci-lint run` plus a TODO/FIXME/BUG grep in non-Go files),
  `make lint-fix` (`golangci-lint run --fix`), and `make fmt`
  (`golangci-lint fmt`).
- `~/.agents/bin/submit` does not run a check; run lint and tests before
  submitting, or rely on the repository's CI.
- For lint configuration, linter selection, nolint directives and
  interpreting output, use the `golang-lint` skill, if available.

### golangci-lint configuration

Use the template in `~/.agents/golangci.yml`; copy it to the repository root
as `.golangci.yml` and adjust the project-specific entries (the `ireturn`
allow list and the `gci` localmodule section).

Tested with golangci-lint v2.13.0 or newer:

- `wsl_v5` replaced `wsl` in v2.2.0.
- `clickhouselint` was added in v2.12.0.
- `gomodguard_v2` replaced `gomodguard` in v2.12.0.
- `exhaustruct_v5` replaced `exhaustruct` in v2.13.0.
