<h1><picture><source media="(prefers-color-scheme: dark)" srcset="brand/name-dark.svg"><img src="brand/name-light.svg" alt="Flight Manual" height="64"></picture></h1>

**A documentation site from a folder of Markdown.** Fast builds, search with no server, link and accessibility checks, light and dark themes. A ztcl project.

**Docs:** https://beetlebug.org/flight-manual/

Flight Manual makes a docs site from one folder of Markdown files. It is a program of [ztcl](https://github.com/beetlebugorg/ztcl), and it reads Markdown with `ztcl::markdown`. The docs site is built by Flight Manual from [docs/](docs/README.md).

## What it makes

Version 1.0.0-alpha.11 makes a static site:

- a page for each Markdown file, with a menu in groups, a table of contents, and the links to the previous and the next page;
- the highlight of code in Tcl, the shell, Zig, and JSON, the admonitions of GitHub, and tables;
- a light and a dark theme with no script, and a search that needs no server;
- `sitemap.xml`, `llms.txt`, and `llms-full.txt`;
- an error for each dead link and each missing anchor, and a warning for each picture with no alternative text, each heading that skips a level, and each pair of colors below the contrast of WCAG 2.2 AA (`-strict` makes them errors).

A site has one style: a built-in style (`modern`, `manual`, `swiss`, `book`, or `beetlebug`), or a folder of its own with its templates and style sheets. A site can add plugins: Tcl files that run in a sandbox and change the pages.

It also makes a PDF book of the site and a PDF of each page, and a search panel that runs Tcl in the browser. The design is [docs/dev/markdown.md](https://github.com/beetlebugorg/ztcl/blob/main/docs/dev/markdown.md) of ztcl.

## GitHub Action

The action of this repository builds a site in a workflow of GitHub Actions. It downloads the program of a release, checks it against `SHA256SUMS`, and keeps it in the cache of the runner:

```yaml
      - uses: actions/checkout@v5
      - uses: beetlebugorg/flight-manual@v1.0.0-alpha.11
        with:
          args: -strict
      - uses: actions/upload-pages-artifact@v3
        with:
          path: _site
```

The inputs are `version`, `site`, `out`, `args`, `check`, and `archive`. [Deploy to GitHub Pages](docs/guides/deploy.md) has the full workflow and each input. `@v1` gets the last release of version 1 after the first release with no `-` in its version.

## Install

Install it with `brew install beetlebugorg/tap/flight-manual`, or download the archive of your platform (Linux or macOS, on x86_64 or arm64) from the [release](https://github.com/beetlebugorg/flight-manual/releases/tag/v1.0.0-alpha.11), and run the program `flight-manual` in it: one file with the Tcl runtime in it. [Install](docs/install.md) has the steps.

## Example

A small site has a site file, `site.fm`, and a folder `docs/` of Markdown files:

```
format  1
title   Basic
url     https://example.com/basic/
```

```sh
flight-manual build _site       # a page for each .md file of docs/, in _site/
flight-manual build -strict _site
flight-manual version
```

[A first site](docs/first-site.md) has the steps. [Examples](docs/examples.md) has eight complete sites: a site with groups of pages, a README site, a command reference, an API reference from a data file, a plugin, a style of its own, one site in each built-in style, and a site that keeps its old links.

## Documentation

- [The docs site](https://beetlebug.org/flight-manual/), built from [docs/](docs/README.md).
- [A first site](docs/first-site.md), [Examples](docs/examples.md), and [Install](docs/install.md).
- [The site file](docs/reference/site-file.md), [Commands](docs/reference/commands.md), and [Deploy to GitHub Pages](docs/guides/deploy.md).
- [CHANGELOG.md](CHANGELOG.md): the changes of each version.

## Status

The current version is 1.0.0-alpha.11, an alpha. The [issues](https://github.com/beetlebugorg/flight-manual/issues) and the [milestones](https://github.com/beetlebugorg/flight-manual/milestones) have the roadmap. [PROCESS.md](PROCESS.md) has the work model: one owner, and AI sessions that do the work.

## Contributing

A contribution to Flight Manual starts with an [issue](https://github.com/beetlebugorg/flight-manual/issues/new/choose) of a form. [CONTRIBUTING.md](CONTRIBUTING.md) has the steps, and [ISSUES.md](ISSUES.md) has the facts that each form must give.

To work on Flight Manual, put the ztcl of `.github/actions/setup-ztcl/action.yml` on the PATH, as CI does:

```sh
ztcl test                       # the tests of tests/
ztcl build                      # build/flight-manual: one file with the runtime
./build/flight-manual version
tests/examples.sh               # build each site of examples/ and compare it with tests/expected/
build/flight-manual build -strict _site   # the docs site of this repository
```

[PROCESS.md](PROCESS.md) has the work model, [AGENTS.md](AGENTS.md) the rules for an AI agent of the project, and [WRITING.md](WRITING.md) the rules of the text.

## Contact

Open an [issue](https://github.com/beetlebugorg/flight-manual/issues/new/choose) for a bug, a request, or a question. Report a security problem in private, as [SECURITY.md](SECURITY.md) says.

## License

Flight Manual is under the MIT license ([LICENSE](LICENSE)).
