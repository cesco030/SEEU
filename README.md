# SEEU - packages

**To download the objects save file of a version, use the
[Releases](https://github.com/cesco030/SEEU/releases) page of the
repository** (the newest: [latest release](https://github.com/cesco030/SEEU/releases/latest)).

This branch holds everything a build produced, one folder for each version.
Every package was built on PUB400.COM, a public IBM i system, from the sources
of this repository: the commit named in the file `COMMIT` of the folder (it
carries the tag `v<version>`), compiled there by `src/build.sh` in library CESCO2.
`build.log` holds the messages of that build. When a folder arrives here, the
workflow of this branch makes the release of its tag and attaches the objects
save file.

| File | What |
|---|---|
| `seeu-<version>-objects.savf` | program, command and help panel group SEEU: `RSTOBJ OBJ(SEEU) SAVLIB(CESCO2) ...` (the same file as in the release) |
| `seeu-<version>-sources.savf` | the sources as a save file of stream files |
| `README.md` | features, install, update, build from the sources |
| `SEEU-help.html` | the help of the command as a page |
| `LICENSE` | MIT |
| `build.log`, `COMMIT`, `SHA256SUMS` | the messages of the build, the commit it was built from, checksums |

A folder with a file `WITHDRAWN.md` would be a version that must not be
installed; the file says why. None so far.

Download a save file in binary, check it with `sha256sum -c SHA256SUMS`, and
follow the README of the folder.

Experimental software, offered as it is, without support or warranty of any kind.
