# A first site

Go back to [the start](../index.md) or [install](../install.md#check).

## The site file

The site file names the pages.

```tcl
# A proc with a default value.
proc greet {{name "pad"}} {
    puts "Hello, $name"
    return 1
}
```

```sh
flight-manual build "$HOME/site" # the output folder
```

> [!TIP]
> Put the site file at the top of the repository.

## The pages

A page is a Markdown file.

### A table

| Key | Value |
|---|---|
| `title` | The name of the site |

```json
{"title": "Basic", "pages": 3, "draft": false}
```
