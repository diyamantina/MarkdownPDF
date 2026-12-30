---
title: A render cannot be stopped
state: closed
labels: [enhancement]
created: 2026-12-30
updated: 2026-12-30
---

A book of 700 pages takes the better part of a minute on a busy Mac. When the person closes the window or chooses another kind, the work goes on to its
end.

- [x] A render that runs in a cancelled task ends soon and throws `CancellationError`.

Held by `StoppedRenderTests`. A stopped render never returns a document. How soon it ends is in `Knowledge/stopping-a-render.md`.
