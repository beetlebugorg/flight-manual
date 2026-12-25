# Contributing

A contribution to Flight Manual starts with an issue of a form.

1. Open an [issue](https://github.com/beetlebugorg/flight-manual/issues/new/choose) with the form **Bug**, **Idea**, or **Question**. For a bug, give the smallest site that shows it, the output of Flight Manual, and the output that you expect. For an idea, give the use that you have for it. [ISSUES.md](https://github.com/beetlebugorg/flight-manual/blob/main/ISSUES.md) has the facts that each form must give.
2. A maintainer reads the issue and asks questions there. When the work is clear, the owner approves it and the issue goes into a milestone.
3. An AI agent of the project does the work of the issue: the code, the tests, and the docs, on a branch. A maintainer reads the branch, and the lander puts it on main.

Do not open a pull request yourself. An issue is the start of each change, so that the maintainer and you agree on the work before the agent starts it.

Report a security problem in private, as [SECURITY.md](SECURITY.md) says. Do not file a public issue for it.

## Rules for the work

These rules are for the agents and the maintainers.

1. Read [WRITING.md](WRITING.md) and [AGENTS.md](AGENTS.md).
2. Run `ztcl test`. Each test must pass.
3. Push the branch as `land/NAME` on the newest main, with a commit that names its issue. `tools/land.tcl` puts it on main.

Text and scripts that you post in an issue can go into the project under the MIT license. Do not post code copied from a project with a copyleft license.
