# Tally

Tally counts the lines, the words, and the records of text files. It reads a file once, and prints one line for each count. This site is the sample of the style gallery of Flight Manual: each built-in style shows the same pages.

## What it does

1. Tally reads each file of the command line.
2. It counts the units of the option `-by`: lines, words, or records.
3. It prints a table, or JSON with the option `-json`.

![The flow of Tally: files go in, counts come out.](images/flow.svg)

> [!NOTE]
> Tally reads a file as UTF-8. A byte that is not UTF-8 is one character.

## Install

```sh
tally version
# tally 2.4.1
```

| Platform | File | Size |
|---|---|---:|
| Linux x86-64 | `tally-linux-x86_64` | 1.2 MB |
| macOS arm64 | `tally-macos-arm64` | 1.1 MB |
| Windows x86-64 | `tally-windows-x86_64.exe` | 1.3 MB |

Next: [Count the words of a file](guide/count.md).
