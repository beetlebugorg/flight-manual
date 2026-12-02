# Review a page

This page is the checklist of a review of a page of docs. Go through it before a page goes out, or give it to an agent with the page.

## The build

1. `flight-manual build -strict _site` gives no error and no warning.
2. The page is in the list of pages of the site file, in the right group.

## The page

1. The first sentence says what the reader gets.
2. The page has one kind: start, guide, reference, or explanation.
3. The sections follow the order of its kind ([The page](pages.md#the-order-of-the-sections)).
4. Each step is a command, with its output.
5. Each list is a set or a sequence, and each comparison is a table.
6. Each picture has a text that says what it shows, and a tool of the repository made it.
7. The page says what does not work and what was not tested.
8. The page ends with a link to the next page.

## The sentences

1. Each sentence has one idea, and 25 words or fewer.
2. The voice is active, and the tense is present.
3. Each term is the term of the other pages.
4. The page has no idiom, metaphor, or praise.
5. A search for `will`, `should`, `may`, `just`, `simply`, `easy`, and `—` finds no word that you cannot defend.

## The facts

1. Each command of the page ran, and the output on the page is its output.
2. Each example is in a place where CI runs it.
3. Each number has its source or its date.

## The reader

1. A reader with no knowledge of the project can do the task with this page and its links.
2. To test it, give an agent with no other context only the docs and the task. Write down each question that it asks, and add each answer to the docs.

Next: [Instructions for an agent](agents.md).
