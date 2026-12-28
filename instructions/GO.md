# Go repository agent instructions

Go conventions shared across my Go repositories. General rules live in
`~/.agents/PERSONAL.md`; project specifics live in the repo's `AGENTS.md`.

## Testing

Specs use **Ginkgo** containers and **Gomega** matchers; run the project's
test command (e.g. `make test`).

### Spec names must form sentences

Ginkgo space-joins container and leaf text; failure output puts `[It]` before
the leaf (read as "it"). Write node texts so the line reads as a sentence:

- **`Describe`** — a clause: gerund ("Loading the configuration") or
  preposition ("In the CLI surface"); never a bare identifier.
- **`Context` / `DescribeTable`** — a `when`/`for` clause ("when the config
  file is malformed").
- **`It` / `Entry`** — a bare verb phrase ("rejects a scalar"); must add a
  predicate, never just repeat the argument; never starts with `when`/`for`.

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

For `DescribeTable`, entries name what the shared body does for that case:
name the result when the outcome varies ("returns true for a newer config
version"), the violation when uniform ("rejects a non-string key").

### Assertion style

- Inline the producing call in `Expect(...)` when all trailing return values
  should be nil/zero (Gomega requires that; you can't know them before calling).
- To assert a trailing error: `Expect(f()).Error().To(...)` (Gomega >= v1.17.0).
  `.Error().To(HaveOccurred())` still needs the other returns zero-valued when
  the error is non-nil; `.Error().NotTo(HaveOccurred())` does not. Otherwise
  assign and assert separately. State a minimum Gomega version if relying on
  `.Error()`.
- Helpers own repeated boilerplate assertions (assert internally via
  `GinkgoHelper()`); specs own case-specific ones — the spec asserts only what
  varies.
- Assert error types/fields where a type exists; message substrings only for
  untyped errors or process boundaries (stderr).
- `Equal` is type-strict: prefer `BeEquivalentTo` when types differ only
  incidentally (e.g. `[]byte` vs `string`).
- Build subprocess env with `GinkgoT().Setenv` plus `os.Environ()`, never
  `append(os.Environ(), "X=y")`: a duplicate leaves exec using the last entry
  while scanners see the first (inherited) value.

## Linting and formatting

- Lint with golangci-lint (v2 `.golangci.yml`); format with `golangci-lint fmt`
  (gofumpt + gci).
- Project commands may be available as: `make check` (format, lint, test),
  `make lint` (`golangci-lint run` plus a TODO/FIXME/BUG grep in non-Go files),
  `make lint-fix` (`golangci-lint run --fix`), `make fmt` (`golangci-lint fmt`).
- `~/.agents/bin/submit` runs no check; run lint and tests before submitting,
  or rely on CI.
- Lint config, linter selection, nolint directives, output: use the
  `golang-lint` skill, if available.
- Template: copy `~/.agents/golangci.yml` to `.golangci.yml`; adjust the
  `ireturn` allow list and `gci` localmodule section. Tested with v2.13.0+:
  `wsl_v5` replaced `wsl` (v2.2.0); `clickhouselint` added (v2.12.0);
  `gomodguard_v2` replaced `gomodguard` (v2.12.0); `exhaustruct_v5` replaced
  `exhaustruct` (v2.13.0).
