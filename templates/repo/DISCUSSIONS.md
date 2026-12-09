# Discussions

<!-- shared: start -->
Nothing from Discussions goes into the work queue without the owner's approval. A discussion is a request, not a task.

This page is for a person or an AI agent who starts a GitHub Discussion of {NAME} to report a bug, give an idea, or ask a question.

## Before you write

- Search the Discussions and the issues first. If your topic is there, add to it, or link it from yours.
- Give each discussion one topic. Two bugs are two discussions.
- Pick the category: **Bug**, **Idea**, or **Question**. The form of each category asks for the facts below.
- Do not report a security problem in a discussion. Report it in private, as [SECURITY.md](SECURITY.md) says.

## How to write

- Follow [WRITING.md](WRITING.md): short sentences, one fact each.
- Give facts that a reader can check: a version, a command, an output. Leave out how you feel about the bug and what you did before it.
- Paste text as text.
- Leave out private data: names of people, user names, host names, paths of your home folder, tokens, and keys. Change them in the logs that you paste.
- Do not post code copied from a project with a copyleft license. Text and scripts of a discussion can go into the project under the {LICENSE} license.
<!-- shared: end -->

## A bug

The coordinator of the project must run your input and see the fault. Give:

| Field | What to give |
|---|---|
| Version | The line of the version command of {NAME}. |
| System | The OS, its version, and the CPU, such as `Windows 11, x86_64` or `macOS 15, arm64`. |
| Install | Where the program came from: a release download, Homebrew, a package, or a build of a commit. |
| Input | The smallest input that shows the fault, which runs as it is, with no file of yours. |
| Command | The exact command line, with its flags. |
| Expected | The result that you expect, as text. |
| Got | The result that you got, as text: the output and the error message. |
| How often | Each time, or how many runs of how many. |

A project adds the fields of its own faults to this table.

## An idea

The owner decides which ideas the project takes. Give the facts that help the decision:

| Field | What to give |
|---|---|
| The problem | Who needs it, and what they do today in its place. Start with the problem, not with the solution. |
| The surface | The commands, the options, or the keys that you propose, with one example. |
| What it must not break | The rules of [AGENTS.md](AGENTS.md) that the idea touches. Say how the idea keeps them. |
| Size | Your guess: a small change, a new command, or a new module. |
| Alternatives | What you tried, and why it does not solve the problem. |

<!-- shared: start -->
## A question

Say what you read first: the page of the docs, the reference, or the example. Then ask the question. The answer can become a change of that page.

## What happens next

1. The coordinator of the project reads the discussion and gives it one label:
   - **needs-info**: a fact is missing. The coordinator asks for it in the discussion.
   - **ready**: the discussion has what the work needs.
   - **duplicate**: another discussion or issue has the topic. The coordinator links it.
   - **declined**: the project does not take it. The coordinator says why.
2. For a discussion that is ready, the coordinator writes a summary for the queue: the scope, the checks that show the work is done, and the platforms.
3. The owner approves the summary or not. With the approval, the coordinator makes an issue and links it from the discussion.
4. An agent of the project does the work of the issue. The project gives no dates.
<!-- shared: end -->
