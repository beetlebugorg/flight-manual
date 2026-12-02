# Plugin example

The plugin `plugins/extra.tcl` of this site has two hooks. The hook `fence` shows a code block with the language `tree` as a list of files:

```tree
site.fm
plugins/
  extra.tcl
docs/
  index.md
```

The hook `source` changes the text `{{version}}` to the version: this is version {{version}}. The hook `link` makes a link `issue:12` go to [the issue 12](issue:12) of the repository. The hook `head` adds a meta line, and the hook `files` writes [version.txt](https://example.com/plugin/version.txt).

The hook `html` adds the link "Edit this page" at the end of each page.
