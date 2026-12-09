# Contributing

<!-- shared: start -->
A contribution to {NAME} starts in GitHub Discussions.

1. Start a [Discussion](https://github.com/{REPO}/discussions). For a bug, give the facts that [DISCUSSIONS.md](https://github.com/{REPO}/blob/main/DISCUSSIONS.md) asks for, with the smallest input that shows the fault. For an idea, give the use that you have for it.
2. A maintainer reads the Discussion and asks questions there. When the work is clear, the maintainer makes an issue from it.
3. An AI agent of the project does the work of the issue: the code, the tests, and the pull request. A maintainer reviews the pull request and merges it.

Do not open an issue or a pull request yourself. A Discussion is the start of each change, so that the maintainer and you agree on the work before the agent starts it.

Report a security problem in private, as [SECURITY.md](SECURITY.md) says. Do not use a Discussion for it.

Text and scripts that you post in a Discussion can go into the project under the {LICENSE} license. Do not post code copied from a project with a copyleft license.
<!-- shared: end -->

## Rules for the work

These rules are for the agents and the maintainers.

1. Read [WRITING.md](WRITING.md) and [AGENTS.md](AGENTS.md).
2. Run the build command and the test command of [AGENTS.md](AGENTS.md). The pass counts must not drop.
3. Open a PR that names its issue. PRs merge by rebase.
