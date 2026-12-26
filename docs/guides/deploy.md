# Deploy to GitHub Pages

This guide publishes a site on GitHub Pages, with a workflow of GitHub Actions that builds it on each push to `main`. Turn on GitHub Pages for the repository first, with "GitHub Actions" as the source.

## The workflow

Put this file in `.github/workflows/docs.yml` of the repository of the site:

```yaml
name: Docs
on:
  push:
    branches: [main]
  workflow_dispatch:
permissions:
  contents: read
  pages: write
  id-token: write
concurrency:
  group: pages
  cancel-in-progress: true
jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v5
      - uses: beetlebugorg/flight-manual@v1.0.0-alpha.12
        with:
          args: -strict
          check: true
      - uses: actions/upload-pages-artifact@v3
        with:
          path: _site
  deploy:
    needs: build
    runs-on: ubuntu-latest
    environment:
      name: github-pages
      url: ${{ steps.deployment.outputs.page_url }}
    steps:
      - id: deployment
        uses: actions/deploy-pages@v4
```

The job `build` needs only `contents: read`. The job `deploy` needs `pages: write` to publish, and `id-token: write` for the token that `actions/deploy-pages` gets from GitHub. The group `pages` stops an old run when a new push starts one.

The action of Flight Manual downloads the program of the release for the runner, checks it against the file `SHA256SUMS` of the release, and keeps it in the cache of the runner. It then builds the site of `site.fm` into `_site`. The program has the Tcl runtime in it, so the job needs no other setup. Linux and macOS runners on x86_64 and arm64 can run it.

Pin each action to a commit for a production site, as the workflows of this repository do.

## The version

`@v1.0.0-alpha.12` is the version of the action and of the program. Version 1.0.0-alpha.12 is a prerelease. A release with no `-` in its version also moves the major tag, such as `v1`, to its commit, so `@v1` gets the last release of version 1. No release has moved `v1` yet.

The input `version` sets another version of the program, or `latest` for the latest release.

## The PDF

The PDF book and the PDF of each page are on when the site file has the key `pdf` ([Make a PDF book](pdf.md)):

```
pdf {
    subtitle  {Docs sites from Markdown}
    publisher beetlebug
}
```

The build then writes the book, such as `flight-manual.pdf`, and the PDF of each page into `_site`, and `actions/upload-pages-artifact` publishes them with the pages.

## The inputs

| Input | Default | What it is |
|---|---|---|
| `version` | The version of the ref of the action, else the latest release | The version of the program, such as `1.0.0-alpha.12`, or `latest`. |
| `site` | `.` | The folder of the site file `site.fm`. |
| `out` | `_site` | The output folder of the site. |
| `args` | | More options of `flight-manual build`, such as `-strict`. |
| `check` | `false` | With `true`, the action runs `flight-manual check` before the build, with `-strict` when `args` has `-strict`. |
| `archive` | | A local release archive in place of the download. When its folder has a file `SHA256SUMS`, the action checks the archive against it. |
| `token` | `github.token` | The token for the GitHub API, to find the latest release. |

The outputs are `out`, the absolute path of the output folder, and `version`, the version of the program.

A site in the folder `docs-site` of the repository, with its output in `public`:

```yaml
      - uses: beetlebugorg/flight-manual@v1.0.0-alpha.12
        with:
          site: docs-site
          out: public
      - uses: actions/upload-pages-artifact@v3
        with:
          path: public
```

## The URL

The key `url` of the site file is the URL of the site on GitHub Pages, such as `https://NAME.github.io/REPO/`. Each page has a canonical link to it, and `sitemap.xml` lists it. The links between the pages are relative, so the site works in each folder of a server.

The docs of Flight Manual are built and published this way by `.github/workflows/docs.yml` of this repository, with the program built from the source.

Next: [Make a PDF book](pdf.md).
