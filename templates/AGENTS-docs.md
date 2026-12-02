## Docs

The docs are in `docs/`, and Flight Manual builds them (`site.fm`).

- Read `WRITING.md` before you write or change a page.
- Give each new page one kind (start, guide, reference, or explanation), and start from its template in `templates/` of Flight Manual.
- Add each new page to the list of pages of `site.fm`.
- Each command, option, and key of the program has a reference entry with an example, in the same PR as the code.
- Run `flight-manual build -strict _site` before each commit that changes `docs/`. It must give no error and no warning.
- In the PR, say what you built and checked, and what you did not check.
