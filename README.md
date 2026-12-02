# Flight Manual

Flight Manual makes a docs site and a PDF book from one folder of Markdown files. It is a program of [ztcl](https://github.com/beetlebugorg/ztcl), and it reads Markdown with `ztcl::markdown`.

> [!NOTE]
> Flight Manual is in its first stage. `build` makes a site of plain pages, and the other commands are not ready. The design is [docs/dev/markdown.md](https://github.com/beetlebugorg/ztcl/blob/main/docs/dev/markdown.md) of ztcl, which the owner approved on 2026-12-02. The [CHANGELOG](CHANGELOG.md) lists what works.

## What it makes

- A static site: the pages, a menu in groups, the previous and the next page, a search box that needs no server, `sitemap.xml`, `llms.txt`, and `llms-full.txt`.
- A check of each link and each anchor, and of each page: a title, a meta description, one h1, and a canonical link.
- The accessibility rules of WCAG 2.2 AA, in the pages and in a check of the built site.
- A tagged PDF (PDF/UA) of the whole site, or of one page or one section, with a title page, the contents with page numbers, running heads, links, and bookmarks.

A site selects its look with one style: the colors, the fonts, the style sheets, and the templates of the site and of the PDF. Flight Manual has the built-in styles `modern` and `1950s`, a style that looks like a flight manual of the 1950s, and the styles of the ztcl, ztk, and Hangar Floor sites. A site can also give a style of its own.

## Use

```sh
flight-manual build OUT        # the site of ./site.fm into the folder OUT
flight-manual check OUT        # the accessibility check of a built site
flight-manual pdf OUT.pdf      # the PDF book
flight-manual version
```

`build`, `help`, and `version` work today. A small site has a site file and a folder of Markdown files:

```
format  1
title   Basic
url     https://example.com/basic/
```

With this `site.fm` and the folder `docs/`, `flight-manual build _site` writes a page for each `.md` file of `docs/`. [examples/basic](examples/basic) is a site with groups of pages and a picture. The [docs](docs/README.md) have the reference of each command, each key of the site file, and each slot of a template.

## Build from source

Flight Manual needs a ztcl with the module `ztcl::markdown` on the PATH. No release of ztcl has the module yet, so build ztcl from its main branch at the commit of `.github/actions/setup-ztcl/action.yml`.

```sh
ztcl test                       # the tests of tests/
ztcl build                      # build/flight-manual: one file with the runtime
./build/flight-manual version
tests/examples.sh               # build each site of examples/ and compare it with tests/expected/
```

## Project

- [CONTRIBUTING.md](CONTRIBUTING.md): how a change starts.
- [SECURITY.md](SECURITY.md): how to report a security problem.
- [PROCESS.md](PROCESS.md): the work model.
- [AGENTS.md](AGENTS.md): the rules for an AI agent of the project.
- [WRITING.md](WRITING.md): the rules of the text.

Flight Manual is under the MIT license ([LICENSE](LICENSE)).
