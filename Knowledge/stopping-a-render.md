# Stopping a render

`render` and `renderWithReport` ask `Task.checkCancellation()` before each source, each block, each embedded font and each page that is written, and once more
when the file is made, so a stopped render never returns a document (`StoppedRenderTests`).

MEASURED (debug build, a source of 3000 headings with a paragraph and a list each, 4.1 s for a whole render, stopped at 12 points of the way): 0.01 s or
less while the pages are laid out, 0.36 s while the source is parsed, 1.5 s at most while the file is written. The parser does not ask: it cannot throw. A
release build was not measured.

The question costs nothing outside a task. It is asked in the thread of the render, so a program that wants to stop one runs it in a `Task` and
cancels that.
