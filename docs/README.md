# Flight Manual

Flight Manual makes a docs site from a folder of Markdown files and one site file. It is one program file with the Tcl runtime of [ztcl](https://github.com/beetlebugorg/ztcl) in it, and it needs no other program.

```sh title="Shell"
flight-manual build -strict _site
```

This command reads `site.fm` and the Markdown files of `docs/`, checks each link, and writes a static site to `_site/`: the pages, a menu, a search, and `sitemap.xml`.

## Get the alpha

The current version is 1.0.0-alpha.1, the first release. It is an alpha: the keys of the site file, the slots of a template, and the hooks of a plugin can change before 1.0.0. Install it with Homebrew on macOS or Linux:

```sh title="Shell"
brew install beetlebugorg/tap/flight-manual
flight-manual version
```

Or download the archive of your platform from the [release](https://github.com/beetlebugorg/flight-manual/releases/tag/v1.0.0-alpha.1), and run the program in it:

```sh title="Shell"
curl -fsSL https://github.com/beetlebugorg/flight-manual/releases/download/v1.0.0-alpha.1/flight-manual-1.0.0-alpha.1-x86_64-linux.tar.gz | tar xz
./flight-manual-1.0.0-alpha.1-x86_64-linux/flight-manual version
```

The archives are for Linux and macOS, on x86_64 and arm64. [Install](install.md) has the name of each archive and the check of its SHA-256.

## Start

Do these pages in order. After them, you have a site on your own machine.

1. [What Flight Manual is](what-it-is.md): what it makes, and what it does not do.
2. [Install](install.md): the program for Linux or macOS, from a release.
3. [A first site](first-site.md): a site file, two pages, and a build.
4. [Examples](examples.md): seven complete sites, from a README site to a style of its own.

## Guides

Each guide does one task, in the order of a real project.

- [Write the pages](guides/write.md): links, pictures, code, notes, and tables.
- [Give a site its look](guides/style.md): the built-in style, or a style of your own.
- [Search](guides/search.md): turn the search on or off, and test it.
- [Check a site](guides/check.md): fix each error and warning, and stop a bad build in CI.
- [Deploy to GitHub Pages](guides/deploy.md): a workflow that builds the site on each push.
- [Make a PDF book](guides/pdf.md): the book of all the pages, and a PDF of each page.
- [Move from another generator](guides/move.md): the steps, and a compare of the old and the new site.
- [Extend a site with a plugin](guides/extend.md): change the pages with Tcl.

## Write good documentation

Rules for docs that a person or an AI agent can follow, with the docs of ztcl and ztk as the examples.

- [Write good documentation](writing/README.md): why the rules, and the order of the pages.
- [The voice](writing/voice.md), [The page](writing/pages.md), [Reference and examples](writing/reference.md), [Review a page](writing/review.md), and [Instructions for an agent](writing/agents.md).

## Reference

Each fact of the program, complete and exact.

- [Commands](reference/commands.md): each command and option of `flight-manual`.
- [The site file](reference/site-file.md): each key of the site file, and the list of pages.
- [Styles and templates](reference/templates.md): the style folder, the slots of a template, and the rules of the page template.
- [Search](reference/search.md): the search page, the index, and a query.
- [Plugins](reference/plugins.md): the hooks of a plugin and its sandbox.
- [The checks](reference/checks.md): each error and warning of a build.

## Explanation

- [How a build works](explanation/build.md): the steps from the site file to the output folder.

Next: [What Flight Manual is](what-it-is.md).
