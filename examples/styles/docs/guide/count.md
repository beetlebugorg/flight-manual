# Count the words of a file

This guide counts the words of a file, then the records of a log.

## Count the words

Give the file and the unit:

```sh
tally -by words notes.txt
```

The result is one line for each file, and a total:

```text
notes.txt      1,204
total          1,204
```

## Count the records

A record starts with a date. Give the pattern of the start of a record:

```sh
tally -by records -start '^\d{4}-\d{2}-\d{2}' app.log
```

> [!WARNING]
> A pattern that matches no line gives one record: the whole file.

### Count in a script

The library has the same counts. In Tcl:

```tcl
package require tally
set n [tally::count words notes.txt]
puts "notes.txt has $n words"   ;# notes.txt has 1204 words
```

### Read the JSON

With `-json`, the result is one object:

```json
{"file": "notes.txt", "unit": "words", "count": 1204}
```

Next: [Commands](../reference/commands.md).
