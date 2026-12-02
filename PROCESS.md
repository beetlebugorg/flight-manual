# Development process

Flight Manual has the work model of ztcl: one owner, one coordinator, and one worker for each platform. Each of them but the owner is an AI session. [PROCESS.md of ztcl](https://github.com/beetlebugorg/ztcl/blob/main/PROCESS.md) has the roles, the pace, the loop of test and merge, and the rules of the coordinator. This page gives what differs for Flight Manual.

## The owner

The owner gives the goals and the order of the work, and makes each decision that changes the design, the accessibility rules, the security rules, a built-in style, or the public text of the project.

## The gate

Before each merge, the coordinator runs the gate on a tree with the open PRs that are ready:

1. `ztcl test`: the tests of `tests/`.
2. `ztcl build`, and `build/flight-manual version`.
3. From the stage of the site generator on: the build of each example of `examples/` and its compare with the expected output, the build of the site of Flight Manual, and its accessibility check.
4. From the move of each site on: the build of the site of ztcl, ztk, and Hangar Floor at a fixed commit, with an empty diff from the expected output.

A check that CI runs is also in the gate.

## The work with ztcl

Flight Manual uses `ztcl::markdown` and the modules of ztcl for the PDF. A fault of ztcl gets an issue in ztcl, and the work of Flight Manual waits for its fix or works around it with a comment that names the issue. The CI of Flight Manual pins a release of ztcl in `.github/actions/setup-ztcl`.

## Issues

The work of Flight Manual is tracked in the issues of ztcl while this repository has limited issues. Each PR names its issue.

## Releases

A release has a tag `vX.Y.Z`, the notes from CHANGELOG.md, and the program of `ztcl build` for each platform. The coordinator makes the release when the owner asks.
