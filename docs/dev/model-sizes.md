# Sizes of the meaning model

This page compares meaning models of different sizes for the search of the ztcl site and the ztk site.
It gives the size that the sites use, and the reason.

## The pick

The sites keep the current default model: 0.5 MB, 64 dimensions, and 4,096 words (format 3).
The model does not change.
The 0.5 MB point of the sweep has 60 dimensions, so that it fits 0.5 MB. The default has 64.

A larger model does not find better pages.
Quality stops at 0.5 MB for both sites, and the 2 MB model is worse for ztcl.
The limit is the form of the model (a mean of word vectors), not the number of bytes.

The runs of 4 MB, 8 MB, and 16 MB stopped before their end.
The large sizes come back later on the GPU with the GPT-style model.

## Quality against size

![First-result score on the fresh questions against the size of the model](model-sizes.svg)

The chart shows the top 1 and the top 3 score on the fresh questions.
The fresh questions are 100 questions for each site that no training run saw (`tests/quality/*-meaning-fresh.txt`).

## The table

### ztcl

| Size | Form | Data | Bytes (gzip) | Name | Typo | Prefix | Made question | Fresh top 1 / top 3 | Query 1x: median / slowest | Query 4x: median / slowest | Load: 10 Mbit + parse | Train | Peak memory |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 0.25 MB | 30 dims, 4096 words | same | 0.29 MB (0.20 MB) | 100% | 98.8% | 96.6% | 62.8% | 41 / 56 | 40 / 409 ms | 140 / 1574 ms | 0.16 + 0.17 s | 140 s | 1.0 GB |
| 0.5 MB | 60 dims, 4096 words | same | 0.50 MB (0.35 MB) | 100% | 98.8% | 96.6% | 60.5% | 43 / 62 | 50 / 372 ms | 193 / 1322 ms | 0.28 + 0.51 s | 98 s | 0.9 GB |
| 0.5 MB | 60 dims, 4096 words | scaled | 0.50 MB (0.35 MB) | 100% | 98.8% | 96.6% | 74.4% | 39 / 59 | 35 / 237 ms | 162 / 1301 ms | 0.28 + 0.18 s | 105 s | 0.4 GB |
| 1 MB | 76 dims, 8192 words | same | 1.11 MB (0.79 MB) | 100% | 98.4% | 96.6% | 62.8% | 44 / 59 | 37 / 485 ms | 179 / 1217 ms | 0.63 + 0.49 s | 344 s | 2.9 GB |
| 1 MB | 76 dims, 8192 words | scaled | 1.11 MB (0.79 MB) | 100% | 98.4% | 96.6% | 77.9% | 39 / 57 | 50 / 459 ms | 274 / 1947 ms | 0.63 + 0.51 s | 329 s | 0.5 GB |
| 2 MB | 152 dims, 8192 words | same | 2.05 MB (1.49 MB) | 100% | 98.4% | 96.6% | 66.3% | 32 / 56 | 36 / 294 ms | 189 / 1564 ms | 1.19 + 0.53 s | 706 s | 3.0 GB |
| 2 MB | 152 dims, 8192 words | scaled | 2.05 MB (1.49 MB) | 100% | 98.4% | 96.6% | 80.2% | 36 / 61 | 35 / 286 ms | 172 / 1038 ms | 1.19 + 0.45 s | 166 s | 0.6 GB |
| 2.5 MB | 192 dims, 8192 words | same | 2.54 MB (1.86 MB) | 100% | 98.4% | 96.6% | 66.3% | 30 / 52 | 35 / 446 ms | 158 / 2065 ms | 1.49 + 0.40 s | 1022 s | 3.8 GB |
| no model | | | | 100% | 96.7% | 96.6% | 53.5% | 10 / 19 | | | | | |

### ztk

| Size | Form | Data | Bytes (gzip) | Name | Typo | Prefix | Made question | Fresh top 1 / top 3 | Query 1x: median / slowest | Query 4x: median / slowest | Load: 10 Mbit + parse | Train | Peak memory |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| 0.25 MB | 30 dims, 4096 words | same | 0.28 MB (0.19 MB) | 100% | 99.7% | 100.0% | 66.7% | 24 / 32 | 33 / 121 ms | 127 / 481 ms | 0.15 + 0.12 s | 95 s | 0.9 GB |
| 0.5 MB | 60 dims, 4096 words | same | 0.47 MB (0.34 MB) | 100% | 99.7% | 100.0% | 61.9% | 25 / 35 | 32 / 169 ms | 225 / 1356 ms | 0.27 + 0.18 s | 119 s | 1.1 GB |
| 0.5 MB | 60 dims, 4096 words | scaled | 0.47 MB (0.34 MB) | 100% | 99.7% | 100.0% | 71.4% | 23 / 31 | 71 / 333 ms | 298 / 1028 ms | 0.27 + 0.47 s | 115 s | 0.3 GB |
| 1 MB | 76 dims, 8192 words | same | 1.07 MB (0.76 MB) | 100% | 99.4% | 100.0% | 66.7% | 24 / 33 | 36 / 144 ms | 186 / 810 ms | 0.61 + 0.28 s | 273 s | 3.4 GB |
| 1 MB | 76 dims, 8192 words | scaled | 1.07 MB (0.76 MB) | 100% | 99.5% | 100.0% | 76.2% | 24 / 30 | 35 / 170 ms | 188 / 627 ms | 0.61 + 0.92 s | 125 s | 0.4 GB |
| 2 MB | 152 dims, 8192 words | same | 1.99 MB (1.45 MB) | 100% | 99.4% | 100.0% | 81.0% | 25 / 35 | 49 / 379 ms | 215 / 724 ms | 1.16 + 0.97 s | 827 s | 3.0 GB |
| 2 MB | 152 dims, 8192 words | scaled | 1.99 MB (1.45 MB) | 100% | 99.5% | 100.0% | 81.0% | 25 / 33 | 51 / 240 ms | 149 / 749 ms | 1.16 + 0.35 s | 137 s | 0.5 GB |
| no model | | | | 100% | 95.6% | 100.0% | 61.9% | 18 / 26 | | | | | |

The columns:

- **Size** and **Form**: the target size, the dimensions, and the words of the vocabulary.
- **Data**: "same" trains on the pages, as the default model does. "scaled" adds more sentences for each page and made queries from the descriptions and the option lines, and stops early on held-out sentences.
- **Name**, **Typo**, **Prefix**, and **Made question**: the first-result score of each query class of `tools/meaning-all.tcl`.
- **Fresh**: the top 1 and the top 3 score on the fresh questions.
- **Query 1x** and **Query 4x**: the time of one full query in the browser (wasm), at full CPU speed and with the CPU slowed 4 times.
- **Load**: the time to get the gzip file over 10 Mbit/s, plus the time to parse it in the wasm.
- **Train** and **Peak memory**: the wall time and the peak memory of the training.

"no model" is the search engine with no meaning model.

## Notes on the numbers

- The host had a load of 25 to 36 on 8 cores during the runs. The times have noise. Compare the times in one row with care.
- The scaled runs use the word vectors of the "same" run again, so their train time is only the model step.
- The made-question class goes up with scaled data, but only because the made queries come from the same descriptions as the test queries. The fresh questions do not go up.
- The runs of 4 MB, 8 MB, and 16 MB are not in the table.
- The wasm memory of a model with 8,192 words went over 2 GB in a run that timed each key of 25 queries. The table has no time for each key for this reason.

## Progressive loading

The sites do not need this design now, because the pick is under 1 MB.
Build it only for a model over 1 MB.

The design:

1. Split the model file into a JSON head and int8 blocks.
   - The head has the vocabulary, the scales, and the offset of each block.
   - The token rows go in blocks in order of word frequency.
   - The page rows go in blocks in order of page rank, with the top pages first.
2. Get the head and the first block of each kind at the start. Search with them at once.
3. Get the next blocks with HTTP Range requests while the user types. Each query uses the blocks that it has.
4. Keep each block in the Cache API. The key is the SHA-256 of the model file, so a new model gets new keys.
5. A word with no row yet uses the search engine only, as an unknown word does now.
