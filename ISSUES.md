# Issues

An issue is a request, and the owner approves each request before the work starts.

This page is for a person or an AI agent who opens a GitHub issue of Flight Manual to report a bug, give an idea, or ask a question.

## Before you write

- Search the issues first. If your topic is there, add to it, or link it from yours.
- Give each issue one topic. Two bugs are two issues.
- Pick the form: **Bug**, **Idea**, or **Question**. Each form asks for the facts below.
- Do not report a security problem in an issue. Report it in private, as [SECURITY.md](SECURITY.md) says.

## How to write

- Follow [WRITING.md](WRITING.md): short sentences, one fact each.
- Give facts that a reader can check: a version, a command, an output.
- Paste text as text. A picture is for a fault of the look of a page or of the PDF only.
- Leave out private data: names of people, user names, host names, paths of your home folder, tokens, and keys.
- Do not post code copied from a project with a copyleft license. Text and scripts of an issue can go into the project under the MIT license.

## A bug

The coordinator of the project must build your site and see the fault. Give:

| Field | What to give |
|---|---|
| Version | The line of `flight-manual version`, and the line of `ztcl version`. |
| System | The OS, its version, and the CPU, such as `macOS 15, arm64`. |
| Install | Where the program came from: a release download or a build of a commit. |
| Site | The smallest site that shows the fault: its site file and its pages, as text, with no file of yours. |
| Command | The exact command line, such as `flight-manual build out`. |
| Expected | The output that you expect: the HTML, the page of the PDF, or the message. |
| Got | The output that you got, as text. |
| Browser | For a fault of a page in a browser: the browser and its version. |

## An idea

The owner decides which ideas the project takes. Give:

| Field | What to give |
|---|---|
| The problem | Who needs it, and what they do today in its place. Start with the problem. |
| The surface | The key of the site file, the slot of a template, the hook of a plugin, or the command that you propose, with one example. |
| What it must not break | The accessibility rules, the checks of each built page, and the output of each site that Flight Manual builds today. Say how the idea keeps them. |
| Size | Your guess: a small change, a new option, or a new part. |
| Alternatives | What you tried, and why it does not solve the problem. |

## A question

Say what you read first: the page of the guide, the reference, or the example. Then ask the question. The answer can become a change of that page.

## What happens next

1. The coordinator of the project reads the issue and gives it one label:
   - **needs-info**: a fact is missing. The coordinator asks for it in the issue.
   - **ready**: the issue has what the work needs.
   - **duplicate**: another issue has the topic. The coordinator links it and closes the issue.
   - **declined**: the project does not take it. The coordinator says why and closes the issue.
2. For an issue that is ready, the coordinator writes a summary for the queue: the scope and the checks that show the work is done.
3. The owner approves the summary or not. With the approval, the issue goes into a milestone.
4. An agent of the project does the work. The project gives no dates.
