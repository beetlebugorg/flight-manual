# Changes

## Unreleased

- The project files: README, CONTRIBUTING, SECURITY, PROCESS, AGENTS, WRITING, DISCUSSIONS, the forms of the discussions, and CI.
- `flight-manual help` and `flight-manual version`.
- `flight-manual build`: a site of plain pages from a folder of Markdown files and a site file, with the page template of a style, the title and the meta description of each page, the links between pages, the anchors of the headings, and the copied assets. Each dead link and each missing anchor is an error.
- The built-in style `modern`, and the example `examples/basic`.
- The menu in groups and parts, the table of contents of a page, and the links to the previous and the next page.
- The highlight of code in Tcl, the shell, Zig, and JSON, the admonitions of GitHub, and tables that scroll on a narrow screen.
- Search with no server: an index made at build time (`search.json`), the search page `search/`, and the form of the slot `{{search}}`.
- A light and a dark theme in `modern`, and `tools/contrast.tcl`, which checks the contrast of each pair of colors of a style sheet.
