# Checking every file the tests render, not a chosen corpus

## Method

MEASURED 2026-12-14 (`scripts/check-written-files.sh`): the tests are built once with `-Xswiftc -DKEEP_WRITTEN_FILES`,
so that each render also writes its file into a temporary folder named by an environment variable; a second run walks
the folder with the byte checks. A build without the flag holds no such code. 9985 files were kept, 6977 of them
distinct, all sound. The walk took about 13 minutes on a loaded machine.

## What it showed

MEASURED: a corpus of documents had not reached a fault in the check itself. A CFF face embedded as a whole OpenType
font was taken for a bare CFF program and the walk crashed with a negative index. A bare CFF starts with its major
version, 1; an OpenType font starts with `OTTO`. A reader of one must refuse the other before reading offsets.
