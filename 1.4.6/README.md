# SEEU - Source Entry Editor Utility for IBM i

A 5250 source editor that looks and works like SEU, with the things you miss
from RDi when you are on a green screen. One program, one command: it edits
source members and IFS stream files, in 24x80 and 27x132.

**Download:** [seeu-1.4.6-objects.savf](https://github.com/cesco030/SEEU/releases/download/v1.4.6/seeu-1.4.6-objects.savf)
(release [v1.4.6](https://github.com/cesco030/SEEU/releases/tag/v1.4.6), built on PUB400.COM from this repository) - [install](#install)

> **Experimental.** A spare-time project, offered as it is: no support, no
> warranty, no promise of updates. It is used every day on real sources, but
> try it on copies first. Issues and pull requests are read, maybe not answered.

| | |
|---|---|
| ![F4 after a period lists the subfields, also of nested data structures](screenshots/f4-nested-ds.png) | ![F6 outline with the indicators](screenshots/f6-outline-indicators.png) |
| F4 after a period: subfields, also of nested and LIKEDS data structures | F6 outline, with set/tested counts of every indicator |
| ![LINT](screenshots/lint.png) | ![F22 on a procedure](screenshots/f22-symbol.png) |
| LINT: unused names, unchecked SQL, shadowing, missing /COPY... | F22: what a name is, where it is defined and used |
| ![Option 5 on an indicator](screenshots/indicator-references.png) | ![SEARCH across members](screenshots/search.png) |
| Tabs, and every reference to an indicator | SEARCH across the members of a file, a library or an IFS tree |

## Features

- **SEU as you know it:** the same displays, line commands (A B C CC D DD I M MM O
  RP W X...), FIND / CHANGE, F4 prompts for RPG IV, RPG III and DDS, syntax check
  of each record (RPG IV fixed and free, RPG III, CL / CMD / binder source through
  the command analyzer).
- **F7 Verify or Compile:** the compiler checks the records on the display, or
  compiles the source into a program, module or service program (RPGLE,
  SQLRPGLE, CLLE), a file (PF, LF, DSPF, PRTF; an existing PF is changed with
  CHGPF and keeps its data), a command or a panel group. The errors land on
  their records (F8 = next); F4 shows the command in the IBM i prompter first;
  an ILE object gets its source file and member in DSPOBJD, as OPM objects do.
- **Free-form RPG like in RDi:** Enter opens and splits lines, indentation
  follows the blocks (`INDENT` re-indents a member), F18 jumps between the start,
  middle and end of a block, `CHECK` finds blocks that are not closed.
- **F6 Outline:** control options, files, constants, fields, data structures,
  prototypes, procedures, subroutines, SQL cursors, compile-time data and
  indicators (how often each is set and tested; option 5 lists the references).
- **F22 Symbol:** kind, definition, local or global, uses and sets, references;
  return value and parameters of a procedure; names from /COPY members and from
  externally described files; `BACK` returns.
- **F4 Completion** in free-form code: names, operation codes, built-in functions
  with their parameters; after a period the subfields (LIKEDS, EXTNAME files,
  nested data structures).
- **/COPY** members are found as the compiler finds them; F22 opens one in a tab.
- **LINT:** unused definitions, local names hiding global ones, missing /COPY,
  SQL without an SQLCODE check, `SELECT *`, old operation codes, numbered
  indicators, deep nesting, repeated literals...
- **Tabs:** up to 12 sources open at once (`OPEN`, `TAB`).
- **SEARCH** a string in every member of a file or a library, or in a directory
  tree of stream files, in about a second for 100 000 records.
- **Undo / redo** (F2, `UNDO`, `REDO`), 100 steps.
- **F1 help** on every display and every command.
- One object for every EBCDIC CCSID.

## Install

IBM i 7.5. The objects were saved from library CESCO2 on PUB400; restore them
into any library (here `SEEU`).

1. Download `seeu-1.4.6-objects.savf` from the release.
2. Put it on the IBM i in binary, for example into `/tmp` with ACS or FTP, then:
   ```
   CRTSAVF FILE(QGPL/SEEU)
   CPYFRMSTMF FROMSTMF('/tmp/seeu-1.4.6-objects.savf') TOMBR('/QSYS.LIB/QGPL.LIB/SEEU.FILE') MBROPT(*REPLACE) CVTDTA(*NONE)
   CRTLIB LIB(SEEU)
   RSTOBJ OBJ(SEEU) SAVLIB(CESCO2) DEV(*SAVF) SAVF(QGPL/SEEU) RSTLIB(SEEU)
   ```
   (FTP: `binary`, then `put seeu-1.4.6-objects.savf QGPL/SEEU` into an existing save file.
   A library in an independent ASP needs `RSTASPDEV(<asp>)` on RSTOBJ.)
3. The command finds its program and help through the library list. Either
   `ADDLIBLE SEEU`, or tie it to its library once:
   ```
   CHGCMD CMD(SEEU/SEEU) PGM(SEEU/SEEU) HLPPNLGRP(SEEU/SEEU)
   ```
4. The three objects (program, command, panel group) come with `*PUBLIC *USE`.

**Update:** the same RSTOBJ over the library, when nobody is using SEEU. If objects
are not restored because their owner differs, add `ALWOBJDIF(*OWNER)` (needs
*ALLOBJ) or delete the three objects first. If you used the CHGCMD of step 3, run
it again: the restored command names `*LIBL`.

**Remove:** `DLTPGM SEEU/SEEU`, `DLTCMD SEEU/SEEU`, `DLTPNLGRP SEEU/SEEU`.

## Use

```
SEEU SRCFILE(MYLIB/QRPGLESRC) SRCMBR(ORDERS)       edit a member
SEEU SRCFILE(MYLIB/QRPGLESRC) SRCMBR(ORDERS) OPTION(5)   browse
SEEU STMF('/home/me/src/orders.sqlrpgle')          edit a stream file
SEEU                                               the last source again
```

F1 explains each display, key and command. Settings (roll, sizes, LINT rules...)
are kept in `.seeurc` in your home directory.

## Build from the sources

Needs the ILE RPG compiler and the SQL precompiler (CRTSQLRPGI). Copy `src` to
a directory of the IFS, then from QSH or PASE:

```
cd /home/me/seeu/src && sh build.sh MYLIB
```

It compiles the twelve modules, binds program SEEU, and creates the panel group
and the command in MYLIB (and the source file MYLIB/SEEUSRC for them).

## Licence

MIT, see [LICENSE](LICENSE).
