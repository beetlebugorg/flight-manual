# Development process

Flight Manual has the work model of ztcl: one owner, one coordinator, and one worker for each platform. Each of them but the owner is an AI session. [PROCESS.md of ztcl](https://github.com/beetlebugorg/ztcl/blob/main/PROCESS.md) has the roles, the pace, the loop of test and merge, and the rules of the coordinator. This page gives what differs for Flight Manual.

## The owner

The owner gives the goals and the order of the work, and makes each decision that changes the design, the accessibility rules, the security rules, a built-in style, or the public text of the project.

## The lander

`tools/land.tcl` is the only way to main. An author pushes a branch `land/NAME` on the newest main, after `tclsh tools/land.tcl -dry`, and the lander runs the checks of the files that the branch changes, and fast-forwards main to it. It writes no commit, so each commit keeps the signature of its author. Nobody moves main by hand, and there are no pull requests. `tclsh tools/land.tcl -why FILE` gives the checks of a file.

The checks are the gate, and the job "Test and build" of CI:

1. `ztcl test`: the tests of `tests/`. It runs for each branch.
2. `ztcl build`, `build/flight-manual version`, and its help.
3. The build of each example of `examples/` and its compare with the expected output, the build of the site of Flight Manual with `-strict`, and its check in a browser.
4. The pins of the panel, the files of `brand/`, the contrast of each built-in style, and the limits of a build.

A check that needs the network, as the quality of the search on the sites of ztcl and ztk, stays in CI.

## The work with ztcl

Flight Manual uses `ztcl::markdown` and the modules of ztcl for the PDF. A fault of ztcl gets an issue in ztcl, and the work of Flight Manual waits for its fix or works around it with a comment that names the issue. The CI of Flight Manual pins a release of ztcl in `.github/actions/setup-ztcl`.

## Issues

The work of Flight Manual is tracked in the issues of ztcl while this repository has limited issues. Each branch names its issue in a commit.

## Releases

A release has a tag `vX.Y.Z`, the notes from CHANGELOG.md, and the program of `ztcl build` for each platform. The coordinator makes the release when the owner asks.
