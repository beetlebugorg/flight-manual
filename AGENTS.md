# Agent instructions

Flight Manual makes a docs site and a PDF book from Markdown. It is a ztcl project: `ztcl.project` names its main script, its files, its capabilities, and its tests. It reads Markdown with `ztcl::markdown`.

Read [WRITING.md](WRITING.md) before you write code comments, commits, or PRs. Read [PROCESS.md](PROCESS.md) for the work model. Read the design, [docs/dev/markdown.md of ztcl](https://github.com/beetlebugorg/ztcl/blob/main/docs/dev/markdown.md), before you change the program. An agent that reports a bug or asks for a feature in a GitHub Discussion follows [DISCUSSIONS.md](DISCUSSIONS.md).

## Commands

Use ztcl 1.0.0-beta.7 or later.

| Command | What it does |
|---|---|
| `ztcl test` | Runs the tests of `tests/`. |
| `ztcl run ARGS` | Runs the program from the source. |
| `ztcl build` | Makes `build/flight-manual`: one file with the runtime and `lib/`. |

## Rules

1. Run `ztcl test` before each commit. The tests must pass.
2. Keep the logic in `lib/`, with no access to the host, so the tests call it directly. `main.tcl` reads and writes the files, and does what the result of `lib/` says.
3. Give the program only the capabilities of `ztcl.project`. A new capability is a decision of the owner.
4. A plugin of a site runs in a child interpreter with only the capabilities that its site file names.
5. Keep the accessibility rules of the design. A style or a template cannot turn them off, and a check of the output fails when one breaks.
6. Add no dependency outside ztcl. Copy no code from a project with a copyleft license. Credit each source in the docs.
7. Start each source file with a comment that explains what it does, and an SPDX line for MIT.
8. Each command and each option of the program, each key of the site file, each slot of a template, and each hook of a plugin goes in with its entry in the reference of `docs/`, in the same PR.

## Commits and merges

- Follow the commit rules in WRITING.md.
- Merge by rebase only. Keep merge commits out of PR branches.
