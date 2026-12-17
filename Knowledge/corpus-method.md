# The byte baseline: 210 PDFs that must not change when code moves

## Why

A move of code (a rename, an extraction into another package) must change no output. The only check that says so is a comparison of bytes, not of "looks the same". The corpus is the set of inputs and the folder of the PDFs they produced before the move.

## What it holds

MEASURED 2026-12-05 (the folders `Tests/MarkdownPDFTests/CorpusTests.swift` reads, counted at `a675236`; the corpus was not rendered for this count): 42 documents, each written with 5 option sets, 210 files. The documents are 18 fixtures, 8 showcase fixtures, 6 documents of the repository and 10 generated documents that nest lists and quotes from 30 to 34 levels, around the parser's limit of 32. The first version held 38 documents and 190 files.

## How it is made

1. Write every PDF into a folder.
2. Write the whole set a second time into another folder and compare the two with `diff -r`. MEASURED: equal, 0 differences. If they differ, the output is not deterministic and no baseline can be taken.
3. Keep the first folder as the baseline. After a move, write the set again and compare. Any difference is a change of behaviour, to be explained or reverted.

## The planted faults

A comparison that cannot fail proves nothing. Two faults are planted and each must turn the comparison red (the counts are of the first corpus, 190 files):

- MEASURED: a soft line break read as a hard one: 120 of 190 files differ.
- MEASURED: the depth limit of 32 read as 31: 5 of 190 files differ (the generated quote documents at depth 32).

The second fault was not caught by the first version of the corpus, whose generated documents stopped below the limit. It was added after that miss.

## Limits

- DOCUMENTED (the test file header): the corpus covers the options of its 5 sets only; an option outside them is not compared.
- UNVERIFIED: that the output is equal on a second machine. The two runs of step 2 ran on one machine.
- MEASURED: a run that waits for another with `while pgrep -f NAME` finds the NAME in its own command line and waits for ever. Wait for the process number, or for
  a file the other run writes at its end.
