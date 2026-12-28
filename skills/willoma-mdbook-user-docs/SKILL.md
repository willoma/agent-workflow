---
name: willoma-mdbook-user-docs
description: mdBook user documentation conventions — layout, book.toml, writing, local build, and GitHub Pages and Forgejo git-pages CI workflows. Use when writing or updating user docs or docs CI.
---

# User documentation (mdBook)

Conventions for repositories that publish a user manual with mdBook.

## Layout

- `docs/user/` — mdBook source (`src = "user"`), one Markdown file per topic.
- `docs/user/SUMMARY.md` — table of contents; every page is linked from it.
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

Set `site-url` to where the site is served: `/<project>/` for a project site,
`/` for a user or organization root site. The forge URL and default branch
fill the repository and edit links.

## Writing

- One topic per file, linked from `SUMMARY.md`.
- Describe behavior as implemented; state the documented version ("as of
  version X") when the manual lags the code.
- Link between pages with relative Markdown links (`[topic](topic.md)`).

## Build locally

```sh
mdbook build docs/   # output in docs/book/
mdbook serve docs/   # live preview
```

CI uses mdBook v0.5.4.

## CI: GitHub Pages (`.github/workflows/docs.yml`)

Builds on pushes to the default branch and on pull requests when
`docs/user/**`, `docs/book.toml`, or the workflow changes. Manual dispatches
always run; `paths` applies only to `push` and `pull_request`. Non-PR runs
upload `docs/book/` as the Pages artifact and deploy it to GitHub Pages; enable
Pages with GitHub Actions as the source. Adjust the branch and paths.

```yaml
name: Docs
on:
  push:
    branches: [main]
    paths: ['docs/user/**', 'docs/book.toml', '.github/workflows/docs.yml']
  pull_request:
    paths: ['docs/user/**', 'docs/book.toml', '.github/workflows/docs.yml']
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
      - run: |
          mkdir -p "$RUNNER_TEMP/mdbook"
          curl -sSL "https://github.com/rust-lang/mdBook/releases/download/${MDBOOK_VERSION}/mdbook-${MDBOOK_VERSION}-x86_64-unknown-linux-gnu.tar.gz" | tar -xz --directory="$RUNNER_TEMP/mdbook"
          echo "$RUNNER_TEMP/mdbook" >> "$GITHUB_PATH"
      - run: mdbook build docs/
      - uses: actions/configure-pages@v6
        if: github.event_name != 'pull_request'
      - uses: actions/upload-pages-artifact@v5
        if: github.event_name != 'pull_request'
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
      - id: deployment
        uses: actions/deploy-pages@v5
```

## CI: Forgejo (`.forgejo/workflows/docs.yml`)

Forgejo has no built-in Pages service: build with Forgejo Actions and publish
`docs/book/` via a git-pages action (e.g. `actions/git-pages@v2`) to a git-pages
provider. Adapt the branch, paths, and `runs-on` label. Set `site` to the
registered site URL; the provider may require DNS authorization or a token.
Branch-deploy providers can instead push the output to a `pages` branch.

```yaml
name: Docs
on:
  push:
    branches: [main]
    paths: ['docs/user/**', 'docs/book.toml', '.forgejo/workflows/docs.yml']
  pull_request:
    paths: ['docs/user/**', 'docs/book.toml', '.forgejo/workflows/docs.yml']
  workflow_dispatch:
env:
  MDBOOK_VERSION: v0.5.4
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v7
      - run: |
          mkdir -p "$RUNNER_TEMP/mdbook"
          curl -sSL "https://github.com/rust-lang/mdBook/releases/download/${MDBOOK_VERSION}/mdbook-${MDBOOK_VERSION}-x86_64-unknown-linux-gnu.tar.gz" | tar -xz --directory="$RUNNER_TEMP/mdbook"
      - run: "$RUNNER_TEMP/mdbook/mdbook" build docs/
      - if: forgejo.event_name != 'pull_request'
        uses: actions/git-pages@v2
        with:
          site: <site-url>
          token: ${{ forgejo.token }}
          source: docs/book/
          strict: true
```
