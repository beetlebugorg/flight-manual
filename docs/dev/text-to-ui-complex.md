# Text to UI: complex windows

[Text to UI](text-to-ui.md) makes one or two widgets from a request. This page is the design of a second path for a whole window: forms, settings windows with tabs, toolbars, master-detail layouts, dialogs, players, and editors. These requests are the goal:

| Request | The window |
|---|---|
| a login form with username and password fields, a remember-me checkbox, and Sign in / Cancel buttons at the bottom right | A form of two rows (a label and an entry, with `-show *` for the password), a checkbutton, and a bar of two buttons at the bottom, aligned right. |
| a settings window with tabs General and Advanced; General has a theme combobox and a font size spinbox | A `ttk::notebook` with two tabs. The tab General has a form of two rows. |
| a toolbar with Open, Save, and a search field on the right, a list on the left and a text area filling the rest | A toolbar row at the top, with the entry at the right end. Under it, a row with a listbox and a text widget that expands. |
| a music player: album art on the left, title and artist labels, a progress slider, and play/pause/next buttons | A row: a canvas on the left, and a column with two labels, a scale, and a bar of three buttons. |

The two paths share the words of the widget kinds (the lexicon below). The path of one or two widgets stays as it is. A request goes to this path when it names a container, has more than two widgets, or has a word of a layout ("toolbar", "tabs", "on the left", "filling the rest").

## The rules of the design

1. **A closed program space.** The model does not write code. It reads the request into a tree of a small grammar, and a canonical emitter writes the ztk code of the tree. So each output is a valid program.
2. **Verified output.** Each result passes the round trip (the tree, its code, and the parse of that code give the same tree), and the check that each content word of the request is in the tree. A result that fails is not shown as an answer. The user gets a message, or chips for the parts that are not clear.
3. **Small and in the browser.** The model file is 1 MB or less, with a limit of about 5 MB in parts that the page loads by byte ranges. The model runs in the ztcl wasm with `ztcl::tensor`. All the logic is Tcl. JavaScript only starts the modules.
4. **Data from a stream.** A generator makes the train data from a seed and an index, with no file. Only the dev set and the test sets are on disk.

## The tree

A node is a Tcl list: `KIND ?-KEY VALUE ...? ?CHILD ...?`. Each child is a node. The keys come first, in a fixed order. The canonical string of a tree is this list with the keys in that order, and two trees are equal when their canonical strings are equal.

```tcl title="Tree"
window -t Login
    {form {entry -t Username} {password -t Password}}
    {checkbutton -t {Remember me}}
    {buttons -place end -align right {button -t {Sign in}} {button -t Cancel}}
```

The kinds:

| Kind | What it is | Children | ztk code |
|---|---|---|---|
| `window` | The root: a column | nodes, one `menubar` | `.`, `wm title` |
| `col`, `row` | A column or a row of nodes | nodes | `ttk::frame`, `pack` |
| `group` | A box with a title (`-t`) | nodes, a column | `ttk::labelframe` |
| `tabs` | Tabs | `tab` nodes | `ttk::notebook` |
| `tab` | One tab (`-t`): a column | nodes | `ttk::frame`, `add -text` |
| `split` | Panes (`-orient h` or `v`) | nodes, the last expands | `ttk::panedwindow` |
| `toolbar` | A row of tools | leaves | `ttk::frame`, `pack -side left` |
| `form` | Rows of a label and a field | leaves with `-t` | `ttk::label`, `grid` |
| `buttons` | A bar of buttons (`-align left`, `center`, or `right`) | `button` nodes | `ttk::frame`, `pack` |
| `menubar` | The menus of the window | `menu` nodes | `menu`, `. configure -menu` |
| `menu` | One menu (`-t`) | `item` and `separator` nodes | `menu`, `add cascade` |

The leaves are `button`, `label`, `entry`, `password`, `checkbutton`, `radiobutton`, `scale`, `combobox`, `spinbox`, `progressbar`, `listbox`, `text`, `canvas` (a picture or a drawing), `separator`, and `item` (a menu entry). A leaf has the key `-t` for its text: the text of a button, a label, or a check; the label of the row of a field in a form; or the placeholder of a field that is not in a form.

**The widget options.** The key `-o` of a node is a dict of the options of its ztk command, such as `{-state disabled -width 20}`, in the order of their names. `lib/text2ui/tree/options.tcl` has the table of the options of each command: the list of `configure` of each command in `ztk --headless`, with a type, the values that the generator draws, and the words of a request for an option. `t2t::optionTable` is the one interface to the table. When the shared table `lib/text2ui/options.tcl` is loaded (`t2u::options`), its words of each option go into the table too: the phrases before and after the value, the adjectives of the values of an enum, and the words of on and off. The shared table has no `canvas`, `ttk::notebook`, `ttk::panedwindow`, or `menu`, and no words for some options, so the types and the values stay those of this file. When two phrases match the words of an option, the phrase with more words wins. A few options come from a key of the tree (`-text` from `-t`, `-orient` of a split), and `-labelwidget` of a group needs a second widget, so the grammar does not have it. A command option (`-command save`) names a proc, and the code has a stub of that proc, so the code runs.

**The layout.** A child of a `window`, `col`, `row`, `tab`, `group`, or `toolbar` has a place on the axis of its parent:

| Key | Values | In a column | In a row |
|---|---|---|---|
| `-place` | `start` (the default) | at the top, in order | at the left, in order |
| | `end` | at the bottom | at the right |
| | `fill` | gets the free height | gets the free width |

A `buttons` bar has `-align` on the other axis. "Sign in and Cancel at the bottom right" is `buttons -place end -align right`. A request does not give each frame: the build (below) adds the rows and columns that its words of a place need.

## The emitter and the parser

`t2t::emit TREE` writes one canonical script. Each node has a path from its place in the tree (`.c1.r2.b1`), so the code of one tree is always the same text. It uses `pack` for columns, rows, toolbars, and bars, `grid` for a form, `ttk::notebook` and `ttk::panedwindow` for tabs and panes, and `menu` for menus. A check or a radio button gets its own variable, so it does not show the mixed state.

`t2t::parse CODE` reads such a script back into a tree, with no interpreter: it splits the commands with `info complete`, reads each command as a list, and rebuilds the tree from the widget commands, the paths, and the `pack`, `grid`, and `add` commands. It also reads code that the user edits, while each command stays in the subset of the emitter. For other code it gives an error, and the page keeps the code as free code with no tree.

**The round trip.** For each tree, `parse (emit TREE)` gives TREE. A test checks it on each tree of the dev set and on 1,000 trees of the stream. A second test runs the code of 1,000 trees of the stream in ztk with `--headless` and checks that each one gives no error. So the generator and the emitter never give code that breaks.

## The lexicon

`lib/text2ui/tree/lex.tcl` has the words of the kinds, the places, and the counts:

- **The kinds.** `t2t::kindOf PHRASE` gives the kind of a phrase, with one edit allowed for a word of 4 letters or more, as `t2u::lookup` does. The words of a leaf kind come from `t2u::kindWords` of `lib/text2ui/lex.tcl` when that file is loaded, plus the words of this file. So a kind word that the path of one or two widgets adds is a kind word here too, with no copy. This file adds the containers ("form", "tabs", "toolbar", "panel", "sidebar", "menu bar", "button bar"), the plurals, and the leaves of the new kinds ("text area", "list", "dropdown", "progress bar", "album art", "image").
- **The places.** `t2t::placeOf PHRASE` gives a place: "on the left", "at the top", "on the right", "at the bottom right", "filling the rest", "that takes the rest of the space".
- **The counts.** "two", "three", "2", "a pair of".

The interface is these three commands and the read of `t2u::kindWords`. This path does not change the files of the path of one or two widgets.

## Mentions and the build

A request does not name the frames of the code. It names things and their places: "a list on the left and a text area filling the rest". So the model reads a request into mentions, and a fixed build turns the mentions into the tree.

A mention is a kind phrase, with its texts, its count, its place, and its parent mention. "Sign in / Cancel buttons at the bottom right" is one mention: the kind `button`, the plural, the texts "Sign in" and "Cancel", and the place `bottom right`. "General has a theme combobox" has a mention of the kind `combobox` with the text "theme", and its parent is the tab "General": a reference by the text of a node.

The build:

1. **The nodes of a mention.** A mention with N texts or a count of N gives N nodes of its kind. A container mention with texts gives a node for each text of the kind of its children: "tabs General and Advanced" gives two `tab` nodes, and "File and Edit menus" two `menu` nodes.
2. **The bars.** Two or more buttons of one mention go in a `buttons` bar. The place of the mention goes to the bar.
3. **The forms.** A field (`entry`, `password`, `combobox`, `spinbox`, `scale`) with a text in a column is the row of a form. The rows that follow each other in one parent go in one `form`.
4. **The order in a column.** The nodes with the place `top` go first, and the nodes with `bottom` go last, with `-place end`. The others keep the order of the request.
5. **A side.** In a column, a node with the place `left` or `right` makes a row: the node, and a column with the nodes after it (up to the nodes at the bottom), with `-place fill`. A node with `fill` after it gets the free space of the row.
6. **The clean up.** A `col` or `row` with one child is that child. A toolbar has the place `top`.

The build is a function, so the gold tree of a generated request is the build of its gold mentions, and a test checks that the build of the mentions of each tree of the dev set gives the tree again.

## The generator

`lib/text2ui/tree/gen.tcl` makes an endless stream. `t2t::gen::sample SEED INDEX` gives a tree, its mentions, and several requests for it, each with the gold label of each token. The same SEED and INDEX give the same sample on each host: the generator has its own random numbers (a linear congruential generator of 32 bits, seeded from SEED and INDEX), and no global state.

1. **The patterns.** A sample starts from a pattern of real apps, with a weight: a form (login, sign up, contact, payment, search), a settings window (tabs, groups), a toolbar with a work area, master and detail (a list and a detail form or text), a dialog (a message, fields, and a bar of buttons), a player, an editor (menus, a toolbar, a text area, a status label), a dashboard (labels, progress bars, a list), and a free mix. A pattern draws its parts: the count of fields, the kinds, the texts from pools of real labels ("Email", "Port", "Font size", "Volume"), the places, and the menus.
2. **The descriptions.** A grammar writes each request from the mentions, with families of paraphrases for each part ("a login form with ...", "i need a sign in screen: ...", "Make a window that has ..."). Each sample gets requests of these styles: short (the main parts only, with the rest of the gold tree from the defaults of its pattern), long (each part), a different order of the parts, the words of a person who does not program ("a box to type the name", "a dropdown") and of a programmer ("an entry", "a ttk::combobox", "pack it right"), lists with commas, slashes, and "and", and typos (15% of the requests get one, 10% one more). A request of a "short" style that leaves out a part gets a gold tree without that part, so the gold is always the tree that the words give.
3. **The labels.** The grammar writes the tokens, so each token has its gold tag and its gold parent with no extra work.
4. **Held out by shape.** The shape of a tree is its canonical string with each text removed. A shape with a hash of 0 mod 10 is held out: the train stream skips it, and the dev set and the test set of generated requests come only from such shapes, with the fixed seeds 1001 (dev, 2,000 requests) and 2002 (test, 2,000 requests). So no test shape is in the train data. The texts of the test set come from separate pools.
5. **The counts.** A train run reports the count of samples it read, and the count of distinct shapes, with a bitmap of 2^25 bits and linear counting.

6. **The options.** Each node gets widget options with a probability of 0.3: one to three options of its command, drawn from the table, with a value that the emitter does not write anyway. The request names each option after its node.
7. **The checks.** `t2t.tcl check` checks for each request: the tokens, the build of its labels, the plan of the generator, and the round trip of the code. `t2t.tcl coverage` counts each option of each command in the train stream and in the held-out samples, and fails when an option of the table never appears. `tests/text2tree-ztk.sh` runs the code of 1,000 windows of the stream in `ztk --headless`, and fails when one gives an error.

Only the dev set, the test sets, and the model go on disk. A dev set of 2,000 requests is about 1 MB.

### The test sets

- **Generated.** The dev set and the test set above, from held-out shapes and texts.
- **Hand.** `tests/text2tree-hand.tcl`: 200 requests (25 of them out of the grammar, with the gold `none`), written as people write them, each with its gold tree. They go in the repository before any parser runs on them, and they are only a test: `eval -set hand` prints only the counts, and no one reads its failures for a fix. A set for fixes is separate.
- **The ztk examples.** The windows of `examples/` and the demos of ztk (`settings.tcl`, `signin.tcl`, `calculator.tcl`, `dashboard.tcl`, and others) as trees of this grammar, with three descriptions of each, written by hand. These windows are real, and the generator did not make them.
- **Fuzz.** A request of the test set with changes that keep the tree: other frames, case, up to three typos, filler words, and a different order of the parts.

## The model

The model reads the tokens of a request and gives the mentions. It is a parser of a graph over the tokens, as a parser of dependencies is:

1. **The input.** A virtual token `ROOT` goes first. Each token has hashed features, as in the model of one or two widgets: the lower word, a prefix and a suffix of 3 letters, the skeleton, the shape, the place in quotes, and the class of the word in the lexicon (kind, container, place, count, cue).
2. **The encoder.** An embedding of V hashed rows (d), two convolutions of width 5 (`window` and `matmul`), and one layer of attention with a mask for each request, so a token reads the whole request.
3. **The tags.** Each token gets one tag: `O` (a filler), `KB` and `KI` (the start and the inside of a kind phrase), `TB` and `TI` (a text), `RB` and `RI` (a reference to a node by its text, as "General has"), `P` (a word of a place), `C` (a count), and `XB` and `XI` (the words of one widget option: "disabled", "width 20", "-relief sunken"). `t2t::opt::read` turns the words of an option into the option and its value, with the phrases of the table first and then the generic form: the name of the option, an optional "set to", and the value.
4. **The parent.** Each token with a tag `KB`, `TB`, `P`, or `C` points to one token: a kind phrase points to its parent (a kind phrase, a reference, or `ROOT`), and a text, a place, or a count points to its mention. The score of a pair is a product of two projections of the encoder (bilinear), plus a bias for the distance of the two tokens, in buckets. The loss is the cross entropy of the tags and of the parent of each token with a parent.
5. **The values.** The kind of a kind phrase, the place of a place phrase, and the count come from the lexicon. A text is a copy of the words of the request. So the model only decides the roles and the links, and a word that it never saw can be a text.

The model trains with the tape of `ztcl::tensor` (`tape`, `xent`, `optimizer adamw`, `clip`), so it needs no backward pass by hand. Sizes: V = 8,192, d = 48, and 96 units in the layers give about 500,000 parameters, 0.5 MB in int8. A larger model goes in only when it is better on the dev set.

### The search and the check

The decoder does not take the best tag of each token only:

1. **The beam.** A beam of 8 tag sequences goes from the first token to the last, with the constraints of the tags (`KI` after `KB` or `KI`, and the same for `TI` and `RI`).
2. **The links.** For each sequence of the beam, each token picks its parent by its score, with the constraints of the grammar: no cycle, a text points to a kind phrase or a reference, and a parent of a node is a container, or a plural kind with texts.
3. **The build and the check.** The mentions go through the build. A candidate stays only when the build gives a tree, the round trip of its code gives the same tree, each content word of the request is in a mention, and each mention has a word of the request.
4. **The result.** The best candidate that passes is the answer. A candidate that has another value for one part (a parent, a place, or a kind), with a probability of a quarter of the best or more, gives a chip for that part: "Save: in the toolbar / under the toolbar". A click on a chip changes only that part. The confidence of the answer is calibrated on the dev set, as in the path of one or two widgets.
5. **No answer.** When no candidate passes, the page shows a message that names the words that did not fit.

## The metrics

`tools/text2ui/tree/t2t.tcl eval` gives, for each set:

- **Exact.** The canonical string of the tree is the gold string.
- **Node F1.** A node is a match when its kind, its text, and the path of kinds from the root are the same. F1 of the nodes of the answer and of the gold.
- **Layout.** The fraction of gold nodes with the same parent kind, the same place, and the same order among their siblings.
- **Round trip.** The fraction of answers that pass the round trip. It must be 100%.
- **No answer.** The fraction of requests with no answer, and the exact match of the requests with an answer.
- **Time.** The median and the 95th percentile of the time of a request in the ztcl wasm in Node.js. The goal is a median under 200 ms.
- **Size.** The bytes of the model file.

**The curve of the data.** A train run writes the dev metrics at 10,000, 30,000, 100,000, 300,000, 1,000,000 samples, and then each 1,000,000. The curve shows where more data stops helping.

## The page

The page "Make a widget" and the panel stay the same. A request that this path reads gets a bigger stage: the box of the live view has the size of the window of the tree. The lamplighter lights the whole window: he walks to the middle of the window, and the night fades over all of it. The chips of parts go under the code.

## The plan

Each step is one PR on `main`.

1. This design.
2. The tree, the emitter, the parser, the build, the lexicon, and the tests of the round trip and of ztk.
3. The generator, the dev and test sets, the hand set of 200, and the trees of the ztk examples.
4. The model, the training from the stream, the search and the check, and the metrics with the curve of the data.
5. The page: the bigger stage, the chips of parts, and the lamplighter on the whole window.

## Limits of the design

- **Relations between siblings.** "A status label below the list" is not a place of the grammar. The build puts the label after the list in its column. That is often the same window.
- **Sizes and colors.** This path has no colors or font sizes. The path of one or two widgets has them.
- **Events.** The code has no commands, so a click on a button has no effect.
- **The generator is the teacher.** The model learns the language of the description grammar. The hand set measures how far that is from the words of people.
