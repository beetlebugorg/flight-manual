# Writing the docs

Read this file before you write or change a page of `docs/`. A person and an AI agent follow the same rules.

## The voice

1. Write one idea in each sentence. Keep a sentence to 25 words or fewer, and an instruction to 20.
2. Use the active voice: "The build writes the page", not "The page is written".
3. Use the present tense for what the program does.
4. Use one word for one thing. When the docs say "site file", do not also say "config".
5. Give an instruction as a command: "Run the build", not "You may want to run the build".
6. Write positive statements: "Use a relative link" in place of "Do not use an absolute link", when both are true.
7. Use no idioms, no metaphors, and no words of praise ("simple", "easy", "powerful", "just").
8. Keep "the" and "a". Keep a group of nouns to three words or fewer.
9. Write numbers of five or more digits with commas: 10,000.
10. Write only facts that you checked. If you did not check a fact, say so in the sentence.

## The page

1. Start with one sentence that says what the reader gets from the page.
2. Give each page one kind: start, guide, reference, or explanation. Use the template of the kind in `templates/`.
3. Put a set of items or a sequence of steps in a list. Put a comparison in a table.
4. Show each command with its output. Use a code block with a language.
5. Give each picture a text that says what it shows.
6. Do not skip a heading level.
7. Say what does not work and what was not tested.
8. End with a link to the next page.

## The examples

1. Each example runs in CI, and CI compares its output.
2. Put a complete site or program in the examples folder, and show parts of it on the page.
3. Make each picture with a tool of the repository, so the next build can make it again.

## Before you publish

1. Build the docs with `flight-manual build -strict _site`. The build must give no error and no warning.
2. Search the new text for these words, and change each one that you cannot defend: `just`, `simply`, `easy`, `will`, `should`, `may`, `—`.
3. Read the page from its first sentence. Check that a new reader can do the task with only this page and the pages it links to.
4. Go through the checklist of the review: [Review a page](https://beetlebug.org/flight-manual/writing/review/).
