# Commands

`tally ?options? FILE...`

Counts the units of each FILE and prints the counts.

## Options

| Option | Value | Default | What it does |
|---|---|---|---|
| `-by` | `lines`, `words`, or `records` | `lines` | The unit to count. |
| `-start` | a pattern | none | The start of a record, with `-by records`. |
| `-json` | none | off | Prints JSON in place of a table. |
| `-total` | `0` or `1` | `1` | Prints the line of the total. |

## Exit codes

- `0`: each file was read.
- `1`: a file was not read. Tally prints the reason and counts the other files.
- `2`: the command line is not correct.

## Examples

Count the lines of two files, with no total:

```sh
tally -total 0 a.txt b.txt
```

> [!TIP]
> Give `-` as a FILE to count the standard input.

## See also

- [Count the words of a file](../guide/count.md)
