# Text to UI

A request in plain words, such as "make me a blue button with the word Action and the words foobar underneath", gives the ztk Tcl code of one or two widgets and a live preview of them, at the same time. A small model in `ztcl::tensor` reads the request. The model does not write free text: it fills the slots of a small UI program, and the program prints as ztk code. So each output is a valid program, and the code always runs.

This page is the design and the state of the prototype. The prototype is in `lib/text2ui/` (no access to the host) and `tools/text2ui/` (the command line, the data, and the test set).

## Scope

The output is one widget, or two widgets and one relation between them. A frame and a group box are empty: there are no grids, nesting, or events.

| Slot | Values |
|---|---|
| kind | `button`, `label`, `entry`, `text` (a text area), `spinbox`, `checkbutton`, `radiobutton`, `combobox` (a dropdown), `listbox`, `scale` (a slider), `progressbar`, `labelframe` (a group box), `frame`, `separator` |
| text | Words copied from the request |
| color | `red`, `orange`, `yellow`, `green`, `teal`, `blue`, `purple`, `pink`, `gray`, `black`, `white`, `brown` |
| size | `small`, `normal`, `large` |
| weight | `normal`, `bold` |
| relation | The place of the second widget: `below`, `above`, `left`, `right` |
| options | Each option of the widget commands of ztk, by its Tk name: `relief=raised`, `state=disabled`, `font={Courier 14}` (see "The options") |

Each color name has one value of the modern theme of ztk (`blue` is `#2563eb`, the accent of ztk). The code gives only `-background`. ztk then picks a text color that has a contrast of 4.5 to 1 on it ([styling of ztk](https://github.com/beetlebugorg/ztk/blob/main/docs/styling.md)).

## The options

A widget has the options of its widget commands in ztk: the ttk command and the classic command of its kind (`ttk::button` and `button`). The option table `lib/text2ui/options.tcl` has each option of each command, with its default, its type, the values of the train data, its phrases, and the name of its chip. The path of complex windows reads the same table.

- `tools/text2ui/optdump.tcl` runs in ztk (`ztk --headless tools/text2ui/optdump.tcl`) and writes the options and defaults of each widget command to `optdump.txt`. So ztk is the source of the list.
- `tools/text2ui/optspec.tcl` has the English of each option, by its name: a phrase before the value ("relief raised", "text color red"), the words after a value ("a 2 pixel border", "a hand cursor", "raised on hover"), a word that is the value ("sunken"), and the phrases of a boolean ("not focusable").
- `text2ui.tcl options` joins the two files and writes `options.tcl`.

The options are a closed grammar, so rules find them before the parse (`t2u::opts::strip` in `lex.tcl`). The longest rule wins. Each run of option words goes out of the request, with the connector words before it ("with", "and", "that is"). So the model and the search read only the kind, the text, the look, and the place, and the model needs no new tag. After the search, each option goes to the widget of its place that has the option. An option between the two widgets goes to the second widget only when only words such as "a" and "one" come before that widget. A word right after a cue of a text ("says Disabled"), and a word with a capital inside the request ("Step 1"), are text.

The keys are the names of the Tk options, with four of text to UI: `look=classic`, `checked=1`, `step`, and `lines` (a count of lines: it makes an entry a text box, and goes in as `height`). The background is the slot `color`.

The code uses ttk by default (`ttk::button`), and the classic widget when the request asks for it ("classic", "old style", "plain tk"), or when an option has no place in ttk ("a button with hover color yellow"). A ttk widget takes a color, a font, a relief, and a border through a style of its own (`ttk::style configure W1.TButton -background #dc2626`), as in Tk.

The page shows a chip for each run of words: the word and its role ("blue: color", "width 20: width", "raised: relief").

**Coverage.** `text2ui.tcl coverage -kinds {button label}` checks each option of each kind: an English in the table, a train phrase of the generator that the strip reads back, a frozen case in `tools/text2ui/kindcases.tcl`, and a chip. It exits 1 at a gap. Coverage of each kind:

| Kind | Commands | Options covered |
|---|---|---|
| button | `ttk::button`, `button` | 35 of 35 |
| label | `ttk::label`, `label` | 30 of 30 |
| entry | `ttk::entry`, `entry` | 35 of 35 |
| text | `text` | 41 of 41 |
| spinbox | `ttk::spinbox`, `spinbox` | 49 of 49 |
| checkbutton | `ttk::checkbutton`, `checkbutton` | 41 of 41 |
| radiobutton | `ttk::radiobutton`, `radiobutton` | 40 of 40 |
| combobox | `ttk::combobox` | 22 of 22 |
| listbox | `listbox` | 26 of 26 |
| scale | `ttk::scale`, `scale` | 33 of 33 |
| progressbar | `ttk::progressbar` | 11 of 11 |
| labelframe | `ttk::labelframe`, `labelframe` | 24 of 24 |
| frame | `ttk::frame`, `frame` | 18 of 18 |
| separator | `ttk::separator` | 5 of 5 |

An option of one command can have its own entry in `optspec.tcl`: `spinbox/wrap` is a boolean (the spinbox wraps at the ends), and `wrap` of a text is a mode (`word`, `char`, `none`). `radiobutton/value` is a word (`value=small`), and the `value` of a slider is a number. A phrase of an option with two types ("value small", "value 30") reads the value of each type. The top of a range is `to` of a slider and a spinbox and `maximum` of a progress bar, and "max 100" gives the key of the kind. A kind with only a ttk command (a dropdown, a progress bar) gets its color in a style. Before an option goes to a widget, its value must fit the type of the option of that kind. The code gives an option only to a command that has it: a classic spinbox has no `-show`.

## The program

The model and the rules give a raw program `{w1 w2 rel}`: the widgets in the order of the request, and the place of `w2` next to `w1`. `t2u::canon` turns it into the canonical program `{layout widgets}`: the widgets in the order of the window, and the layout `single`, `col`, or `row`. "A label above a button" and "a button with a label above it" give one canonical program. The test compares the canonical strings, so a match is exact on each slot.

The code of a program is one command for each widget and one `pack`:

```tcl title="Output"
button .w1 -text Action -background #2563eb
label .w2 -text foobar
pack .w1 .w2 -side top -padx 8 -pady 4
```

An `entry` gets its text with `insert`, and a `scale` gets it as `-label`. A dropdown gets its text as `-placeholder`, and a listbox gets a label next to it. The items of a dropdown go in `-values`, and the items of a listbox go in with `insert`. A count of items with no names ("a dropdown with three colors") gives no program and a message. A size or a weight gives `-font {TkDefaultFont PX ?bold?}` with 10, 13, or 20 pixels.

The result of a request is JSON:

```json title="Output"
{"program":{"layout":"col","widgets":[{"kind":"button","text":"Action","color":"blue","size":"normal","weight":"normal"},{"kind":"label","text":"foobar","color":"","size":"normal","weight":"normal"}]},
 "code":"button .w1 -text Action -background #2563eb\nlabel .w2 -text foobar\npack .w1 .w2 -side top -padx 8 -pady 4",
 "confidence":0.981,"unknown_words":[]}
```

`confidence` is the smallest of these probabilities: the chosen tag of each token, the decision of one or two widgets, and the chosen start of the second widget. The rules give 1. `unknown_words` are the words that the model gave no slot, and whose word feature is not in the train data.

## The model

The model is a tagger of tokens with a second head for the start of the second widget. It is not a decoder, so it cannot write a program that the grammar does not have.

1. **Features.** Each token has 9 features, hashed into V rows of an embedding: the lower word, the prefixes of 2 and 3 letters, the suffixes of 2 and 3 letters, the skeleton (the consonants with no repeats, so "buton" and "button" are equal), the shape (capital, all capitals, digit, punctuation, first token), whether the token is inside quotes, and the class of the word in the closed lists (kind, color, size, weight, a word of a place, a word before a text, or none, with one edit allowed). The sum of the 9 rows is the input of the token.
2. **Layers.** A convolution of width 5 (d to h) with relu, the mean of that layer over the request as a context vector, and a second convolution of width 5 (h to h) plus the context, with relu. A token sees 9 tokens around it, and the context gives it the whole request.
3. **Heads.** Each token gets one of 10 tags: `O`, a slot (`K` kind, `T` text, `C` color, `S` size, `B` bold), or a word of a place with its relation (`RB` below, `RA` above, `RL` left, `RR` right). "A label above a button" tags "above" as `RB`, because the button is below the label: the tag has the canonical relation. A second head gives each token the probability that it starts the phrase of the second widget.
4. **Decoding.** The grammar has a word of a place in each request of two widgets, and none in a request of one widget. So when the probabilities of the relation tags have a sum of 0.5 or more, the token with the best start probability splits the request. The slots before it are of the first widget, and the slots from it are of the second. The words with a `T` tag are the text, copied as they are: the copy mechanism. The words with a `K`, `C`, or `S` tag go through the closed lists of `lib/text2ui/lex.tcl`, with one edit allowed for a word of 4 letters or more. The relation is the relation tag with the largest sum of probabilities, and `below` when there is none.

The forward pass in `lib/text2ui/model.tcl` records its ops on a tape of `ztcl::tensor` (ztcl#1828), and the tape gives the gradients: no backward pass is written by hand. Each convolution is one matrix product of `window`, the 5 shifted rows side by side. `tools/text2ui/text2ui.tcl gradcheck` compares the gradients of the tape with a central difference. A batch puts 8 requests in one column of rows with 4 zero rows between them, so a convolution of one request reads no row of another. The optimizer is Adam (`ztcl::tensor update`), with a lazy update of the embedding rows of the batch only: `gather` takes the rows of the batch, `adam` steps them, and `scatter` writes them back.

### The model file

Each matrix row is int8 with one f32 scale. The biases are f32. A bitmap of V bits marks the word features of the train data, for `unknown_words`.

## The data

`tools/text2ui/gen.tcl` makes the requests from pools of pieces: 30 frames ("make me X", "i need X"), 26 text phrases ("that says T", "with T on it"), color, size, and weight phrases before or after the kind, 15 ways to join a second widget, and the relation phrases. Each request has the tag of each token and the gold program. 15% of the requests get one typo, and 10% one more.

Each pool is split: one entry in three is held out. A train request uses only train entries and the train texts. A held-out request uses at least one held-out entry, and its texts come from a separate list (`foobar`, `Launch`, `Play again`, and others). The 52 requests of `tools/text2ui/handset.tcl` are written by hand, apart from the pools. The train run reads neither.

## The rules

`lib/text2ui/rules.tcl` parses the same grammar with no model: a scan from left to right with the current widget, pending adjectives, text cues, and the two forms of a relation ("with a label under it" and "a label above a button"). It is the baseline, and the fallback when there is no model file. It was written against the train pieces, and then fixed one time after a look at its failures on the hand-written requests (the cues "for" and ":", and "label" as a cue only after "the" or "with").

## Results

The test has 200 held-out requests: 148 generated with held-out pieces and texts (`text2ui.tcl heldout` prints them), and the 52 hand-written requests. A match is exact on the canonical program. Each model has 12,000 train requests and 8 epochs, with batches of 8 and Adam (learning rate 0.003 down to 0.0006). The times are on an x86-64 host with 8 cores and a load of 15 to 24 from other work, with a ReleaseSafe ztcl.

| Parser | Size (V, d, h) | Parameters | File | gzip | Held out | Generated | Hand | Train time |
|---|---|---|---|---|---|---|---|---|
| Rules | | | | | 174/200 (87.0%) | 132/148 | 42/52 | |
| Model S | 1,024, 16, 32 | 25,548 | 31,527 B | 30,484 B | 163/200 (81.5%) | 121/148 | 42/52 | 13 min |
| Model M | 4,096, 32, 64 | 166,796 | 186,984 B | 179,837 B | 156/200 (78.0%) | 117/148 | 39/52 | 19 min |
| Model L | 16,384, 48, 128 | 917,260 | 990,899 B | 944,476 B | 152/200 (76.0%) | 116/148 | 36/52 | 26 min |

- **The size.** The larger models are worse: each one fits the train pieces (a loss below 0.001) and gives less to the held-out pieces. Model S is the best and the smallest, so it is the choice: 31 KB, and 30 KB with gzip. The int8 file gives the same count as the f32 weights (152 and 152 for one run of S with one decoder).
- **Model and rules.** The rules are better by 5.5 points on the generated requests and equal on the hand-written requests. The model does not beat the baseline yet. A second run of S with one more feature (the place of a word of a place) gave 159/200, so the noise of one run is about 2 points.
- **The time of a query.** Native: 1.3 to 2.5 ms for each request, with the decoding in Tcl. The rules use 14 to 35 ms, because of the edit distance in Tcl. In the wasm library of ztcl main (ztcl#1807), in Node.js: the same 163/200, a median of 3.4 ms, a 95th percentile of 8.9 ms, and 39 ms for the load of the model file. The first query is slower (59 ms), because it fills the cache of the word classes.
- **How the design got here.** The first model had 11 tags with the number of the widget (`K1`, `T2`) and a relation head on the mean of the request: 52.5%. The start head and the relation tags gave 61%. The word class feature gave 76%. The grammar rule of the split (a second widget needs a word of a place) and the first kind phrase gave 81.5%. Each of these changes came after a look at the failures of the held-out requests. The rules also had one fix after a look at the failures of the hand-written requests. So both numbers are higher than on requests that no one saw. A new test set is necessary before a decision on the product.

### The hybrid and the fresh set

`lib/text2ui/hybrid.tcl` runs the rules and the model. When they agree, the result is their program. When they disagree, the result is the program of the rules, and the model fills each slot that the rules leave empty at the same place. A bar of confidence for the model to win a conflict made the result worse on the held-out requests: 170 with a bar of 0.9, 174 with 0.99, and 176 with no win.

`tools/text2ui/freshset.tcl` has 100 more hand-written requests. They went in the repository (commit 139b996) before any parser ran on them, and `eval -set fresh` prints only the count unless `-fails fresh` is given.

| Parser | Held out (200) | Fresh (100) | Time for each request |
|---|---|---|---|
| Rules | 174 (87.0%) | 67 (67.0%) | 8 to 21 ms |
| Model S | 163 (81.5%) | 63 (63.0%) | 0.9 to 1.8 ms |
| Hybrid | 176 (88.0%) | 69 (69.0%) | 11 to 18 ms |

The fresh set is 20 points lower for each parser. It is the better measure of requests of people: the held-out requests come from the same kind of templates as the train data, and both parsers had changes after a look at their failures.

The 5 hardest failures of model S:

| Request | Model | Gold | Cause |
|---|---|---|---|
| an orange label with the text Hot and a blue label Cold beside it | `single: label text={Hot Cold} color=blue` | `row: label text=Hot color=orange \| label text=Cold color=blue` | "beside" is a held-out word of a place, so the split rule finds no relation and joins the two widgets. |
| put a text field next to a button that says Go | `row: button text=Go \| entry` | `row: entry \| button text=Go` | "W1 next to W2" is not in the train data (only "next to it"), so the relation has the wrong side. |
| make me a bold yellow coloured btn with the title Black box and add the words "Finish" to the left of it | `row: label text=Finish \| button color=black weight=bold` | `row: label text=Finish \| button text={Black box} color=yellow weight=bold` | A text that starts with a color word: "Black" is tagged as the color. |
| place a button Check out | `single: button text=out` | `single: button text={Check out}` | "Check" is one edit from a kind word ("check box"), and the text has no cue. |
| make a purple button "Sign up" and under it a small label "It is free" | `col: button ... \| label text=It size=small` | `col: button ... \| label text={It is free} size=small` | A quoted text of common words: "is" and "free" get the tag O. A rule that keeps the words between two quote marks fixes it in the decoder. |


## The search decoder

The program space is small: one or two widgets, five slots each, and one relation. So the decoder does not take the best tag of each token. It searches the programs, and it keeps only a program that explains each token of the request (`lib/text2ui/search.tcl`).

1. **Candidates.** Each token gets exactly one label: a filler (`F`), a kind word (`K`), a text word (`T`), a color (`C`), a size (`S`), bold (`B`), or a word of a place (`R`). A text comes only from a run of words of the request: the copy. The words between two quote marks are one text.
2. **Explain all.** The lists of `lex.tcl` allow each label: `K` only on a kind word, `C` only on a color, and so on, with one edit allowed. A color, size, or weight word, or a kind word with one meaning, is never a filler: it is a slot or a part of a text. Each widget has at most one run of kind words, one run of text words, and one of each other slot. The words of a place are one run, and they need a second widget.
3. **The score.** A label gets the log probability of the tagger, divided by a temperature of 2, plus the log probability of a table of token kinds (`lib/text2ui/prior.tcl`, from `text2ui.tcl prior`: the class of the word, its case, and quotes). The start head of the tagger scores the first token of the second widget. A beam of 12 assignments goes from the first token to the last. A label more than 6 below the best label of its token is not tried, so most tokens try one or two labels. Two widgets with no word of a place get a penalty of 4.6.
4. **The result.** The assignments that give the same program join. A softmax of the scores gives the confidence. When the second program has a probability of a quarter of the first or more, the result has it in `alternatives`, and the page shows two chips.
5. **The round trip.** `search::describe` writes the canonical English of a program: "blue button 'Action', and below it label 'foobar'". The rules parse that English back to the same program for each of the 148 generated held-out requests and in the test `text2ui-8`. The chips show this English, so the user reads what the program is, not the request again. With explain-all, each content word of the request is in the English or in a text, by construction.

The lexical search (`lexsearch.tcl`: the same search with count tables and no network) got 45.5% on the held-out requests, so it is not in the branch.

### The fuzzer

`gen::fuzz` makes a request from the held-out pieces and texts, and then changes it with the program kept: a frame that no pool has ("yo, i want X", "X, if possible", "X for my app"), a lower or an upper first letter, and up to three typos. `eval -set fuzz -n 300` runs 300 of them with the seed 777. Each failure is a fix of the lexicon or of the data, not a special case:

- Relation words: "beside", "alongside", "next to", "left of", "right of", "by its side", "before it", and "W1 above W2" with "over", "on top of", "under", and "beneath".
- Texts that are color words or kind words ("Red alert", "White paper", "Button up", "Check in").
- Texts with marks inside a word ("v2.0", "Wi-Fi", "50%"). The tokenizer splits only a mark at the end of a word.
- Filler words before and after the frame, in the train data only ("hi,", "for the form", "thank you"), so a text at the end of a request does not take them in.

### Results of the search

All parsers on the same sets. The fuzz set is 300 requests with the seed 777, the same for each parser. The fresh set is only counted: no one read its failures. S is the first model of the hybrid section. S4 is the same size (25,548 parameters, 31,527 bytes) trained on the new data and the new tokenizer: 16,000 requests, 8 epochs, 18 minutes. S5 adds the filler words around the frame to the train data: 36 minutes on a host with a load of 30 to 40.

| Parser | Held out (200) | Fresh (100) | Fuzz (300) | Native time | Wasm time (median) |
|---|---|---|---|---|---|
| Rules | 175 (87.5%) | 68 (68.0%) | 200 (66.7%) | 20 to 28 ms | |
| Model S, tags | 163 (81.5%) | 65 (65.0%) | 165 (55.0%) | 2 ms | 3.4 ms |
| Hybrid, S | 176 (88.0%) | 69 (69.0%) | 196 (65.3%) | 28 ms | |
| Search, S | 169 (84.5%) | 77 (77.0%) | | 7 ms | |
| Search, S4 | 171 (85.5%) | 81 (81.0%) | 231 (77.0%) | 2.3 to 5.5 ms | 6.8 ms |
| Search, S5 | 175 (87.5%) | 84 (84.0%) | 233 (77.7%) | 3 to 6 ms | 4.7 ms |

- **Fresh.** The search with S5 is 16 points above the rules and 15 points above the hybrid on the requests that no one tuned for.
- **Held out.** The search with S5 is equal to the rules. The rules were fixed against the hand-written part of this set.
- **Fuzz.** 67 of 300 fail (22.3%). Most of the rest are typos of two edits in a kind word ("sidnea" for "slider"), and a text at the end of a request with a word of the frame after it ("Count now").
- **The time.** In the wasm library of ztcl main, in Node.js, with S5: a median of 4.7 ms, a 95th percentile of 31 ms, and 15 ms for the load of the model. The host had a load of 14 to 30 from other work. Natively, the tokens take 0.1 ms, the tagger 0.8 ms, and the search 1.4 ms.
- **The size.** The model file is 31,527 bytes. The plugin sends it as base64: 42,036 bytes.

### Rules of the search, from the case set

`tools/text2ui/caseset.tcl` has 25 hand-written requests of two families that a review found. They went in before the fixes. The first family is a kind word after a text: "a big red Stop button with small text Exit" is a button "Stop" and a label "Exit". The search had both readings at 50%.

- **A kind word names the widget of the text before it.** The second widget does not start at a kind word that comes right after the text of a first widget with no kind.
- **A text runs to the end.** A text that stops before plain words at the end of the request, or before a plain word that is not a filler, gets a penalty. A filler is a function word of English, or a word that the train requests have 90% of the times as a filler (`prior.tcl`). So "a checkbox with Enable sound" keeps "Enable sound".
- **A closing word at the end is not a text.** "now", "ok", "please", "thanks", and "if possible" at the end close the request: "with text Count now" is the text "Count".
- **"one" and "another" repeat the kind.** "a radio button named Card and one named Cash under it" is two radio buttons.
- **More typos.** Two edits for two words of 7 letters or more, and a word of 3 letters that is a word of 4 letters with one letter less ("gey", "tal"), except common words such as "can" and "old".
- **New data.** A text before the kind word ("a red Stop button"), size and color before a bare text ("small text Exit"), a second widget with no word of a place ("with small text Exit" is below), texts of common words ("Keep my place"), filler words at the end, and more typos.

The first fresh set had its failures read for these fixes, so it is now a set for fixes. `tools/text2ui/freshset2.tcl` is the second fresh set: 100 more hand-written requests, committed before any parser ran on them. `eval -set fresh2` prints only the count.

With the model S5 and these rules (no new train run):

| Set | Before | After |
|---|---|---|
| Held out (200) | 175 | 183 (91.5%) |
| Fresh 1, now for fixes (100) | 84 | 89 |
| Fresh 2 (100) | | 76 |
| Fuzz (300) | 233 | 246 (82.0%) |
| Cases (25) | 15 | 8 of the 12 kind cases; the 13 count and scope cases need the check of the scope |

Fresh 2 is the number of requests that no one tuned for. 8 of its 100 have a count or a thing out of scope. With the check of the scope (the next section), fresh 2 is 84 and the case set is 21 of 25.

### Rules of the search, from the fuzzer

Three classes of the fuzz failures get rules in `program` of `lib/text2ui/search.tcl`:

- **The place comes from the words of the relation and their place.** The model often mixed "below" and "above". Now a relation after the second widget, or with a word that points back ("below that", "under it"), says where the second widget goes. A relation right before the second widget, with no such word and no mark between ("a button over a label"), says where the first widget goes. "next to" and "beside" put the second widget to the right. The words allow typos ("belw", "underneatrh").
- **"with the label X" names the text of the widget.** With no relation, and a first widget with no text, "a check box with the label Toggle" is one checkbox. "with a label X" stays a second widget.
- **A text does not end with a word of the relation.** In "the caption Confirm by its side", "by" goes to the relation.

With the model S5:

| Set | Before | After |
|---|---|---|
| Held out (200) | 183 | 190 (95.0%) |
| Fresh 2 (100) | 84 | 87 |
| Fuzz (300) | 246 | 266 (88.7%) |
| Fresh 1, for fixes (100) | 90 | 91 |
| Cases (25) | 21 | 21 |

### No silent wrong answers

`lib/text2ui/scope.tcl` checks a request before the parse, because the program has one or two widgets of six kinds:

- **A count of two** before a plural kind word ("two buttons", "a pair of checkboxes", "2 sliders") is two widgets of that kind. The parse reads the request with "a" and the singular kind word. "side by side", "next to each other", and "in a row" put them in a row. With two texts ("two buttons: Yes and No"), each widget gets its text.
- **A count of three or more** gives no program and a message: "I can make two buttons at most. Three buttons are not supported yet."
- **A thing that is not a widget** ("a login form", "a settings page", "a dropdown menu") gives no program and a message. The check needs no kind word in the request, or an article right before the noun or one word before it, so "a button that says Open menu" stays a button.

The JSON of `t2u::make` has `supported` and `message`. With `supported` false, the pane shows the message and no widget.

**Calibration.** The confidence of the search was a softmax over the programs of the beam, so a wrong program often had 1.000. `text2ui.tcl calib` runs the search on the dev set and 600 fuzz requests of the seed 555, which no test reads. It puts each result in a bin of its raw confidence, and writes the accuracy of each bin, pooled until it does not fall, into `lib/text2ui/calib.tcl`. The pane shows that accuracy: the shown percent is the measured accuracy at that score. With S5, a raw confidence of 0.999 or more shows 93%, and below 0.5 shows 38%.

### Results of the options and the inputs

With the model S5 (no new train run: the model does not read the option words, and a kind word of a text area or a spinbox names its kind through the kind words). The sets:

- **cases.** 40 hand-written requests of the options of a button and a label (group `options`), and 44 of an entry, a text area, and a spinbox (group `inputs`), in `kindcases.tcl`. The tuning reads them.
- **held out.** 50 generated requests with held-out pieces and texts for each group, frozen in `wideset.tcl`. `wideset -groups inputs` added the group `inputs` and kept the group `options` as it was.
- **fresh.** 30 requests of the options of a button and a label, by a writer who did not read the code, frozen in `freshwide.tcl` (group `options`). Only counted. The other groups of the file are for the new kinds.
- **fuzz.** The fuzz set of seed 777 now has options too, so its count is not the count of the old fuzz set.

| Set | Before (main) | With the options |
|---|---|---|
| Held out (200) | 190 | 190 |
| Fresh (100) | 91 | 91 |
| Fresh 2 (100) | 87 | 87 |
| Cases (25) | 21 | 21 |
| Option cases (40) | - | 39 |
| Option held out (50) | - | 44 |
| Option fresh (30) | - | 18 |
| Input cases (44) | - | 44 |
| Input held out (50) | - | 46 |
| Input fresh (25) | 13 | 16 |
| Fuzz (300, with options) | - | 263 |

The fresh group `inputs` has the step of a number field: its gold went from `step=N` to the names of Tk, `increment=N` for a spinbox and `resolution=N` for a slider.

The strip takes about 1 ms for each request.

### Results of the choices

The group `choices` has the check box, the radio button, the dropdown (`ttk::combobox`), and the listbox, with the model S5 (no new train run). The sets are of the same kinds as above: 53 cases in `kindcases.tcl`, 50 held-out requests in `wideset.tcl` (`wideset -groups choices`), and the 25 requests of the group `choices` in `freshwide.tcl`, which the tuning did not read.

| Set | Before | With the choices |
|---|---|---|
| Held out (200) | 190 | 190 |
| Fresh (100) | 91 | 91 |
| Fresh 2 (100) | 87 | 87 |
| Cases (25) | 21 | 21 |
| Choice cases (53) | - | 53 |
| Choice held out (50) | - | 43 |
| Choice fresh (25) | 14 | 16 |

Each program of the choice cases and the choice held-out requests runs in ztk with no error.

### Results of the ranges

The group `ranges` has the slider (`scale`) and the progress bar, with the model S5: 22 cases in `kindcases.tcl`, 50 held-out requests in `wideset.tcl` (`wideset -groups ranges`), and the 25 requests of the group `ranges` in `freshwide.tcl`, which the tuning did not read. The generator no longer gives a progress bar the state disabled, because `ttk::progressbar` has no `-state`.

| Set | Before | With the ranges |
|---|---|---|
| Held out (200) | 190 | 190 |
| Fresh (100) | 91 | 91 |
| Fresh 2 (100) | 87 | 87 |
| Cases (25) | 21 | 21 |
| Range cases (22) | - | 22 |
| Range held out (50) | - | 43 |
| Range fresh (25) | 11 | 16 |

Each program of the range and choice cases and held-out requests runs in ztk with no error.

### Results of the containers

The group `containers` has the group box (`labelframe`), the frame, and the separator, with the model S5: 21 cases in `kindcases.tcl`, 50 held-out requests in `wideset.tcl` (`wideset -groups containers`), and the 25 requests of the group `containers` in `freshwide.tcl`, which the tuning did not read. A frame and a group box get a size of 160 by 80 pixels when the request gives none, so they show. A separator fills the width (or the height, when vertical), and has no width. A title widget (`labelwidget=title`) is a label next to the frame. The phrases of `labelanchor` and `labelwidget` do not start with "label", so "a label anchored west" stays a label.

| Set | Before | With the containers |
|---|---|---|
| Held out (200) | 190 | 190 |
| Fresh (100) | 91 | 91 |
| Fresh 2 (100) | 87 | 87 |
| Cases (25) | 21 | 21 |
| Container cases (21) | - | 21 |
| Container held out (50) | - | 45 |
| Container fresh (25) | 1 | 8 |

Each program of the cases and held-out requests of the choices, the ranges, and the containers runs in ztk with no error.

## The live view

`web/text2ui/plugin.tcl` is a plugin of Flight Manual. A site turns it on in its site file:

```
panel   1
plugins {fm:web/text2ui/plugin.tcl}
allow   {file}
```

1. **The search panel.** The hook `searchext` copies the files of `lib/text2ui/` and `web/text2ui/make.tcl` into `assets/t2u/`, and the panel runs them in its ztcl after `find.tcl` and `panel.tcl`. A query with a kind word and a verb of making, a color, a size, a weight, a text cue, or a quote mark is a request. A hook `rank` puts a result "Make: ..." first, and its pane has the confidence, the chips, the code, the live widget, and the JSON.
2. **A page.** The fence `make-widget` puts the same box on a page, with a field. Its text is the first request, and `?make=TEXT` in the URL replaces it. The box starts the panel at once (`data-fm-start`).
3. **The code.** The code is a text area. A change puts the code in the attribute `data-t2u-code` of the live box. `web/text2ui/live.js` sees the change, and 150 ms later it runs the code on a new canvas in the ztk wasm. An error shows under the canvas, and the last good widget stays. A click of a chip puts the code of that program in both.
4. **The model.** A file `text2ui-model.b64` next to the site file (`text2ui.tcl export MODEL FILE`) is the model. The loader of the panel fetches it with the other files, and `t2u::web::model` loads it when the build of ztcl has `ztcl::tensor`. With no model file, or with no `ztcl::tensor`, the rules give the program. The pin of the panel (`web/ztcl/`, beta.7) has no `ztcl::tensor`, so a site needs the key `wasm` with a ztcl of main after ztcl#1807. The model uses `window` (ztcl#1842), so that ztcl must have it too. A request runs `forward` with no tape (`t2u::model::eager`).
5. **The ztk wasm.** `live.js` loads `play/ztk.js` and `play/ztk.wasm` of the site, or the folder of `<meta name="t2u-ztk">`. The ztk site has both.

6. **The lamplighter.** The widget shows at once, in full light: there is no dark state. The lamplighter has a strip of his own under the widgets. `web/text2ui/lamp.tcl` packs a canvas first, at the bottom of the window, so the widgets never go under him, and the strip grows up to the bottom of the widgets. There he hangs about: a small step or a look to one side every 1.5 to 4 s, from a fixed seed. After each change of the widget (a request, a chip, an edit of the code), he waits 0.7 s, walks under the widget, touches its edge with his lamp (a small glow), and walks back. No key or click is needed. With `prefers-reduced-motion`, he stands still, with no walk and no touch. `ztk --headless tests/lamp-check.tcl` checks that the strip never overlaps the widgets and that he touches each widget one time. The lamplighter is the hero of the game Lamplighter, drawn with the shapes and colors of the 404 page of the site. The code gives no right to the character.

All the logic is Tcl in the wasm: the parser, the request check, the pane, the chips, and the edits. `live.js` only runs code on a canvas, and `panel.js` only fetches files.

## Limits

- **Vocabulary.** The kinds, colors, sizes, and weights are closed lists. "Navy", "a toggle", or "a heading" get no slot or the wrong slot. A new word goes in the list of `lex.tcl` and in the pools of the data.
- **Open requests.** "A login form", "a settings page", or "a button that opens a file" are out of the grammar. The model still gives one or two widgets, and the confidence is not a good signal: "a login form with username and password" gives a bold label with the text "form username password" and a confidence of 0.905, "a settings page" gives 0.683, and "three buttons" gives one button with 1.000. The pane needs a check of its own for an open request, for example a kind word or a text cue in the request, before it shows a preview.
- **Two widgets.** A third widget is dropped. "Three buttons" gives one button.
- **The relation.** The relation is of the second widget to the first. "Next to", "beside", and "after" are `right`.
- **Calibration.** The confidence is a softmax over the programs that the beam keeps, so a request out of the grammar can still get a high value: "two buttons" gives one button with 1.000. The chips show only when two programs of the grammar are close.
- **Texts.** A text is the copied words. A text that is a word of the lists ("a button Red") is a hard case for both parsers. Quotes help.
- **The test set.** The held-out requests come from the same kind of templates as the train data, with other pieces and texts. The hand-written set is small (52). The real accuracy on requests of users is likely lower than the numbers above.

## Commands

Use a ztcl with the tape of `ztcl::tensor` (ztcl#1828 and ztcl#1829, after ztcl 1.0.0-beta.11):

```sh title="Shell"
ztcl --allow file,channels,clock --tclsh tools/text2ui/text2ui.tcl train -size S -n 12000 -epochs 8 -out model.bin
ztcl --allow file,channels,clock --tclsh tools/text2ui/text2ui.tcl eval -model model.bin -fails 1
ztcl --allow file,channels,clock --tclsh tools/text2ui/text2ui.tcl eval            # the rules
ztcl --allow file,channels,clock --tclsh tools/text2ui/text2ui.tcl eval -model model.bin -parser search -set fuzz -n 300
ztcl --allow file,channels,clock --tclsh tools/text2ui/text2ui.tcl prior -n 20000   # writes lib/text2ui/prior.tcl
ztcl --allow file,channels,clock --tclsh tools/text2ui/text2ui.tcl export model.bin text2ui-model.b64
ztcl --allow file,channels,clock --tclsh tools/text2ui/text2ui.tcl options              # writes lib/text2ui/options.tcl
ztcl --allow file,channels,clock --tclsh tools/text2ui/text2ui.tcl coverage -kinds {button label}
ztcl --allow file,channels,clock --tclsh tools/text2ui/text2ui.tcl wideset > tools/text2ui/wideset.tcl
ztcl --allow file,channels,clock --tclsh tools/text2ui/text2ui.tcl query -model model.bin -tcl shot.tcl "make me a blue button with the word Action and the words foobar underneath"
ztk --headless --exit-after-frames 3 --screenshot shot.png shot.tcl
```

`query` prints the JSON and the code, and `-tcl FILE` writes a script for ztk. No model file goes in the repository: the site build makes it.

## Next steps

1. A check for a request out of the grammar (a number of widgets, "a form", "a page"), so the pane says that it cannot make it, and does not show a widget with a high confidence.
2. More hand-written requests from people, and a second fresh set when the first one has had too many looks.
3. The ztk site: `panel 1`, the plugin, a `wasm` folder with a ztcl of main, and the model file. The site has `search 0` now, so the panel waits for the search of the ztk site.
