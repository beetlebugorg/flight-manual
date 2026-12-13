# Repository settings

The settings of each repository of the projects. The check of the repository reads them with `gh repo view`. This file is not copied to a repository.

<!-- shared: start -->
| Setting | Value | `gh repo view --json` key |
|---|---|---|
| Merge commits | off | `mergeCommitAllowed: false` |
| Squash merges | off | `squashMergeAllowed: false` |
| Rebase merges | on | `rebaseMergeAllowed: true` |
| Delete the branch on merge | on | `deleteBranchOnMerge: true` |
| Wiki | off | `hasWikiEnabled: false` |
| Discussions | off | `hasDiscussionsEnabled: false` |
| Description | `NAME: what it is.` and then the facts, such as `Flight Manual: a documentation site from a folder of Markdown. Fast builds, search with no server.` | `description` |
| Homepage | the docs site, with `https://` | `homepageUrl` |

One command sets the first six:

```sh
gh repo edit {REPO} --enable-merge-commit=false --enable-squash-merge=false --enable-rebase-merge --delete-branch-on-merge --enable-wiki=false --enable-discussions=false
```
<!-- shared: end -->
