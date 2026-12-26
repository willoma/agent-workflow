# User documentation (mdBook)

Optional instructions for repositories that publish a user manual with
mdBook. Reference this file from the repository's `AGENTS.md` only when
the repository has user docs.

## Layout

- `docs/user/` — the mdBook source (`src = "user"`), one Markdown file per
  topic.
- `docs/user/SUMMARY.md` — the table of contents; every page is linked
  from it.
- `docs/book.toml` — mdBook configuration.
- `docs/book/` — build output; gitignored (`/docs/book/` in `.gitignore`).
- `docs/README.md` — index of the docs tree (`user/` and any other docs
  directories the repo has).

## book.toml

```toml
[book]
title = "<project>"
description = "User documentation for <project>"
src = "user"
language = "en"

[output.html]
site-url = "/<base-path>/"
git-repository-url = "<forge-url>/<owner>/<project>"
edit-url-template = "<forge-url>/<owner>/<project>/edit/<branch>/docs/{path}"
```

Set `site-url` to the path where the site is served: `/<project>/` for a
project site, `/` for a user or organization root site.

`git-repository-url` and `edit-url-template` use the repository's forge web
URL and default branch.

## Writing

- One topic per file, linked from `SUMMARY.md`.
- Describe the behavior as implemented; state the documented version
  ("as of version X") when the manual lags the code.
- Link between pages with relative Markdown links (`[topic](topic.md)`).

## Build locally

```sh
mdbook build docs/   # output in docs/book/
mdbook serve docs/   # live preview
```

CI uses mdBook v0.5.4.

## CI: GitHub Pages (`.github/workflows/docs.yml`)

The workflow builds the book on pushes to the default branch and on pull
requests when `docs/user/**`, `docs/book.toml`, or the workflow itself
changes. Manual dispatches (`workflow_dispatch`) always run; `paths` applies
only to `push` and `pull_request`.

Non-PR runs upload `docs/book/` as the Pages artifact and deploy it to GitHub
Pages. Enable Pages for the repository with GitHub Actions as the source.

```yaml
name: Docs

on:
  push:
    branches: [main]
    paths:
      - 'docs/user/**'
      - 'docs/book.toml'
      - '.github/workflows/docs.yml'
  pull_request:
    paths:
      - 'docs/user/**'
      - 'docs/book.toml'
      - '.github/workflows/docs.yml'
  workflow_dispatch:

permissions:
  contents: read
  pages: write
  id-token: write

concurrency:
  group: pages
  cancel-in-progress: false

env:
  MDBOOK_VERSION: v0.5.4

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - name: Install mdBook
        run: |
          mkdir -p "$RUNNER_TEMP/mdbook"
          curl -sSL "https://github.com/rust-lang/mdBook/releases/download/${MDBOOK_VERSION}/mdbook-${MDBOOK_VERSION}-x86_64-unknown-linux-gnu.tar.gz" \
            | tar -xz --directory="$RUNNER_TEMP/mdbook"
          echo "$RUNNER_TEMP/mdbook" >> "$GITHUB_PATH"
      - name: Build the book
        run: mdbook build docs/
      - uses: actions/configure-pages@v6
        if: github.event_name != 'pull_request'
      - name: Upload Pages artifact
        if: github.event_name != 'pull_request'
        uses: actions/upload-pages-artifact@v5
        with:
          path: docs/book/

  deploy:
    if: github.event_name != 'pull_request'
    needs: build
    runs-on: ubuntu-latest
    permissions:
      pages: write
      id-token: write
    environment:
      name: github-pages
      url: ${{ steps.deployment.outputs.page_url }}
    steps:
      - name: Deploy to GitHub Pages
        id: deployment
        uses: actions/deploy-pages@v5
```

Adjust the branch (`main`) and paths to the repository.

## CI: Forgejo (`.forgejo/workflows/docs.yml`)

Forgejo has no built-in Pages service. Use Forgejo Actions to build the book
and publish `docs/book/` with a git-pages action (for example
`actions/git-pages@v2`) to a git-pages hosting provider.

```yaml
name: Docs

on:
  push:
    branches: [main]
    paths:
      - 'docs/user/**'
      - 'docs/book.toml'
      - '.forgejo/workflows/docs.yml'
  pull_request:
    paths:
      - 'docs/user/**'
      - 'docs/book.toml'
      - '.forgejo/workflows/docs.yml'
  workflow_dispatch:

env:
  MDBOOK_VERSION: v0.5.4

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - name: Install mdBook
        run: |
          mkdir -p "$RUNNER_TEMP/mdbook"
          curl -sSL "https://github.com/rust-lang/mdBook/releases/download/${MDBOOK_VERSION}/mdbook-${MDBOOK_VERSION}-x86_64-unknown-linux-gnu.tar.gz" \
            | tar -xz --directory="$RUNNER_TEMP/mdbook"
      - name: Build the book
        run: "$RUNNER_TEMP/mdbook/mdbook" build docs/
      - name: Publish to git-pages
        if: forgejo.event_name != 'pull_request'
        uses: actions/git-pages@v2
        with:
          site: <site-url>
          token: ${{ forgejo.token }}
          source: docs/book/
          strict: true
```

Adapt the branch, paths, and `runs-on` label to the repository and the
Forgejo instance. Set `site` to the site URL registered with the git-pages
provider; the provider may require DNS authorization or an access token.
Providers that deploy from a branch can instead push the built output to a
`pages` branch.
