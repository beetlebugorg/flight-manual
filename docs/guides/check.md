# Check a site

This guide fixes the errors and the warnings of a build, and stops a site with a fault in CI.

## Errors

An error stops the build, and the build writes no file. Each line names the file and the fault:

```text title="Output"
flight-manual: docs/index.md: link to a file that is not a page or a file of the site: instal.md
```

Fix the link or the anchor in the Markdown file, then build again. [The checks](../reference/checks.md#errors) lists each error.

## Warnings

A warning does not stop the build:

```text title="Output"
flight-manual: warning: docs/index.md:5: the heading h3 "Deep" skips a level after h1
built 4 pages into _site, with 1 warning
```

A warning of a Markdown page names the file and the line. `flight-manual check` runs the same checks and writes no file:

```console title="Shell"
$ flight-manual check
flight-manual: warning: docs/index.md:5: the heading h3 "Deep" skips a level after h1
checked 4 pages: 1 warning
```

| Warning | Fix |
|---|---|
| A picture with no alternative text | Give the picture a text: `![The menu on a phone](menu.png)`. For a picture that is only decoration, give an empty title: `![](line.svg "")`. |
| A heading that skips a level | Use the next level: `##` after `#`, `###` after `##`. |
| A pair of colors below its contrast | Make the text darker or the background lighter in the style sheet, and build again. |

## Stop a bad build in CI

Run `check -strict` in CI, or build with `-strict`. Each warning is then an error, and the job fails with the exit code 1:

```sh title="Shell"
flight-manual check -strict
flight-manual build -strict _site
```

With `-strict`, a warning prints as an error, with no word `warning:`:

```text title="Output"
flight-manual: docs/index.md:5: the heading h3 "Deep" skips a level after h1
```

## Check the shared files of a repository

Each repository of the projects keeps the shared file set of `templates/repo/` of Flight Manual: WRITING.md, CONTRIBUTING.md, DISCUSSIONS.md, SECURITY.md, CHANGELOG.md, README.md, the discussion forms, and the issue config. `tools/repo-check.tcl` compares a repository with that set:

- Each file of the set is in the repository.
- The text between the lines `shared: start` and `shared: end` is the text of the set. `{NAME}`, `{REPO}`, and `{LICENSE}` of the set match the name, the repository, and the license of the project, the same in each file.
- `CHANGELOG.md` starts with `# Changelog` and `## Unreleased`, and each other section has the form `## vX.Y.Z (YYYY-MM-DD)`.
- With `-github OWNER/REPO`, the settings of the repository are the settings of `templates/repo/settings.md`. The check runs `gh repo view`, with the token of `GH_TOKEN`.

It prints one line for each problem, and exits 1 when it finds one. Run it from the top of Flight Manual, with the folder of the repository:

```sh title="Shell"
ztcl --allow file,channels,exec,package --tclsh tools/repo-check.tcl ../ztcl -github beetlebugorg/ztcl
```

Two lines of the output for ztcl before it had the markers of the set:

```text title="Output"
WRITING.md: has 0 shared parts, and the template has 1
CHANGELOG.md:310: the heading "## v0.2.0-beta (2026-11-25) and earlier" must have the form "## vX.Y.Z (YYYY-MM-DD)"
```

A job of CI runs the check at a pinned commit of Flight Manual, as the docs workflow of jcode pins Flight Manual. A new commit of the set reaches a repository only when the repository moves its pin:

```yaml title=".github/workflows/ci.yml"
  repo:
    name: Compare the repository with the shared file set
    runs-on: ubuntu-latest
    env:
      # A commit of beetlebugorg/flight-manual.
      FLIGHT_MANUAL_COMMIT: 0123456789abcdef0123456789abcdef01234567
    steps:
      - uses: actions/checkout@v5
      # Put ztcl on the PATH here, as the docs workflow does.
      - name: Fetch Flight Manual at the pinned commit
        run: |
          git init -q "$RUNNER_TEMP/fm"
          cd "$RUNNER_TEMP/fm"
          git fetch -q --depth 1 https://github.com/beetlebugorg/flight-manual "$FLIGHT_MANUAL_COMMIT"
          git checkout -q FETCH_HEAD
      - name: Compare the repository with templates/repo
        env:
          GH_TOKEN: ${{ github.token }}
        run: ztcl --allow file,channels,exec,package --tclsh "$RUNNER_TEMP/fm/tools/repo-check.tcl" . -github "$GITHUB_REPOSITORY"
```

`-template DIR` compares with another folder in place of `templates/repo/` of the same checkout.

Next: [Deploy to GitHub Pages](deploy.md).
