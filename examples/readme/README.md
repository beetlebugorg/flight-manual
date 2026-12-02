# Tally

Tally counts the words of a text file and prints the ten most common words.

## Use

```sh
tally notes.txt
```

```text
the 41
a 30
of 22
```

## Options

| Option | What it does |
|---|---|
| `-n N` | Prints the N most common words. The default is 10. |
| `-i` | Counts `The` and `the` as one word. |

## Source

The program is one file, [src/tally.tcl](src/tally.tcl). The [changes](CHANGELOG.md) list each version.
