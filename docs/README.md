# Flight Manual

Flight Manual makes a docs site from one folder of Markdown files and a site file. It is one program file with the Tcl runtime of [ztcl](https://github.com/beetlebugorg/ztcl) in it, and it needs no other program.

## Start

- [Install](install.md): the program for Linux, and the build from source.
- [A first site](first-site.md): a site file, two pages, and a build.
- [Deploy to GitHub Pages](deploy.md): a workflow that builds the site on each push.
- [Move from another generator](move.md): the steps, and a compare of the old and the new site.

## Reference

- [Commands](reference/commands.md): each command and option of `flight-manual`.
- [The site file](reference/site-file.md): each key of the site file, and the list of pages.
- [Styles and templates](reference/templates.md): the style folder, the slots of a template, and the rules of the page template.
- [Search](reference/search.md): the search page and its index.
- [Plugins](reference/plugins.md): the hooks of a plugin and its sandbox.
- [The checks](reference/checks.md): the errors and the warnings of a build, and `-strict`.

## Sites

- [The ztcl docs site](ztcl-site.md): the site of ztcl, built by Flight Manual, and its compare with `tools/build-docs.py` of ztcl.
