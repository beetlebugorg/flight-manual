# Text to UI

A request in plain words, such as "make me a blue button with the word Action and the words foobar underneath", gives the ztk Tcl code of one or two widgets and a live preview of them, at the same time. A small model in `ztcl::tensor` reads the request. The model does not write free text: it fills the slots of a small UI program, and the program prints as ztk code. So each output is a valid program, and the code always runs.

This page is the design and the state of the prototype. The prototype is in `lib/text2ui/` (no access to the host) and `tools/text2ui/` (the command line, the data, and the test set).

## Scope

The output is one widget, or two widgets and one relation between them. There are no frames, grids, nesting, or events.

| Slot | Values |
|---|---|
| kind | `button`, `label`, `entry`, `checkbutton`, `radiobutton`, `scale` |
| text | Words copied from the request |
| color | `red`, `orange`, `yellow`, `green`, `teal`, `blue`, `purple`, `pink`, `gray`, `black`, `white`, `brown` |
| size | `small`, `normal`, `large` |
| weight | `normal`, `bold` |
| relation | The place of the second widget: `below`, `above`, `left`, `right` |

Each color name has one value of the modern theme of ztk (`blue` is `#2563eb`, the accent of ztk). The code gives only `-background`. ztk then picks a text color that has a contrast of 4.5 to 1 on it ([styling of ztk](https://github.com/beetlebugorg/ztk/blob/main/docs/styling.md)).

## The program

The model and the rules give a raw program `{w1 w2 rel}`: the widgets in the order of the request, and the place of `w2` next to `w1`. `t2u::canon` turns it into the canonical program `{layout widgets}`: the widgets in the order of the window, and the layout `single`, `col`, or `row`. "A label above a button" and "a button with a label above it" give one canonical program. The test compares the canonical strings, so a match is exact on each slot.

The code of a program is one command for each widget and one `pack`:

```tcl title="Output"
button .w1 -text Action -background #2563eb
label .w2 -text foobar
pack .w1 .w2 -side top -padx 8 -pady 4
```

An `entry` gets its text with `insert`, and a `scale` gets it as `-label`. A size or a weight gives `-font {TkDefaultFont PX ?bold?}` with 10, 13, or 20 pixels.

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

The backward pass is in `lib/text2ui/model.tcl`, written by hand: the softmax cross entropy of the tags and of the start head, the two convolutions as 5 shifted matrix products, the context path, and the sparse rows of the embedding. `tools/text2ui/text2ui.tcl gradcheck` compares each gradient with a central difference. A batch puts 8 requests in one column of rows with 4 zero rows between them, so a convolution of one request reads no row of another. The optimizer is Adam, with a lazy update of the embedding rows of the batch only.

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


## The live view

In the browser, the search panel of a ztk site already draws live ztk widgets. Text to UI adds one pane to it:

1. The panel runs the parser on the query when the query has a kind word (the word class `kind` of `lex.tcl`).
2. The pane shows the code at the left and the widgets at the right. The code is an editable text. Each change runs the code again in a fresh toplevel of the ztk wasm, after a pause of 150 ms.
3. An error of the edited code shows below the code, and the last good preview stays.

The model runs in the Tcl of the wasm build. The loader in JavaScript only starts the module. The model file is a file of the site, made at the site build by `text2ui.tcl train`. `ztcl::tensor` is in the WebAssembly builds of ztcl since ztcl#1807, with the same bits as the native build, and the ztk wasm gets it at its next pin of ztcl. The model uses only `gather`, `matmul`, `linear`, `softmax`, `relu`, `frombytes`, `raw`, and the arithmetic, so it needs no other change of ztcl. The page loads the model file once with `fetch` in the loader and gives its bytes to `t2u::model::load`.

## Limits

- **Vocabulary.** The kinds, colors, sizes, and weights are closed lists. "Navy", "a toggle", or "a heading" get no slot or the wrong slot. A new word goes in the list of `lex.tcl` and in the pools of the data.
- **Open requests.** "A login form", "a settings page", or "a button that opens a file" are out of the grammar. The model still gives one or two widgets, and the confidence is not a good signal: "a login form with username and password" gives a bold label with the text "form username password" and a confidence of 0.905, "a settings page" gives 0.683, and "three buttons" gives one button with 1.000. The pane needs a check of its own for an open request, for example a kind word or a text cue in the request, before it shows a preview.
- **Two widgets.** A third widget is dropped. "Three buttons" gives one button.
- **The relation.** The relation is of the second widget to the first. "Next to", "beside", and "after" are `right`.
- **Texts.** A text is the copied words. A text that is a word of the lists ("a button Red") is a hard case for both parsers. Quotes help.
- **The test set.** The held-out requests come from the same kind of templates as the train data, with other pieces and texts. The hand-written set is small (52). The real accuracy on requests of users is likely lower than the numbers above.

## Commands

Use a ztcl with `ztcl::tensor` (ztcl 1.0.0-beta.10 or later):

```sh title="Shell"
ztcl --allow file,channels,clock --tclsh tools/text2ui/text2ui.tcl train -size S -n 12000 -epochs 8 -out model.bin
ztcl --allow file,channels,clock --tclsh tools/text2ui/text2ui.tcl eval -model model.bin -fails 1
ztcl --allow file,channels,clock --tclsh tools/text2ui/text2ui.tcl eval            # the rules
ztcl --allow file,channels,clock --tclsh tools/text2ui/text2ui.tcl query -model model.bin -tcl shot.tcl "make me a blue button with the word Action and the words foobar underneath"
ztk --headless --exit-after-frames 3 --screenshot shot.png shot.tcl
```

`query` prints the JSON and the code, and `-tcl FILE` writes a script for ztk. No model file goes in the repository: the site build makes it.

## Next steps

1. Make the model beat the rules before the pane uses it: more kinds of pieces in the data (a split of the pieces by meaning, so a held-out piece has train pieces of the same kind), a decoder rule for quoted texts, and a new test set of requests from people. Until then, the pane uses the rules, and the model runs beside them for a comparison.
2. Measure the time of a query in a browser with the ztk wasm, at its next pin of ztcl.
3. Add the pane to the search panel of the ztk site, with the code and the preview.
4. Log the queries of the pane that get a confidence below 0.5 (on the device only), and add their phrasings to the pools.
