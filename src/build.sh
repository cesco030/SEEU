# SEEU - build on IBM i 7.3 or later, from QSH or PASE:
#   cd /path/to/these/files && sh build.sh MYLIB            (everything)
#   cd /path/to/these/files && sh build.sh MYLIB seeusym    (one module,
#                                                    then the program)
# The program SEEU is bound from twelve modules compiled from the stream
# files in this folder (they share seeu.rpgleinc). The command and its
# help panel group are created from MYLIB/SEEUSRC (RCDLEN 240).
# SEEU_CCSID=1144 sh build.sh MYLIB  builds for another CCSID than the
# job's (a package for a system of that CCSID); default *JOB.
LIB=${1:?give the library: sh build.sh MYLIB [module ...]}
shift
D=$(pwd)
CC=${SEEU_CCSID:-*JOB}
MODS="seeu seeuutl seeuscr seeuio seeusyn seeuedt seeupnl seeublk seeusym seeulnt seeutab seeufnd"
if [ $# -gt 0 ]; then TODO="$*"; ALL=0; else TODO="$MODS"; ALL=1; fi
rc=0
for m in $TODO; do
  if [ -f "$m.sqlrpgle" ]; then
    system "CRTSQLRPGI OBJ($LIB/$m) SRCSTMF('$D/$m.sqlrpgle') OBJTYPE(*MODULE) COMMIT(*NONE) RDB(*LOCAL) DYNUSRPRF(*USER) RPGPPOPT(*LVL2) INCDIR('$D') CVTCCSID($CC) COMPILEOPT('TGTCCSID($CC)') DBGVIEW(*SOURCE) REPLACE(*YES)" || { echo "MODULE $m NOT CREATED"; rc=1; }
  elif [ -f "$m.rpgle" ]; then
    system "CRTRPGMOD MODULE($LIB/$m) SRCSTMF('$D/$m.rpgle') INCDIR('$D') TGTCCSID($CC) DBGVIEW(*SOURCE) REPLACE(*YES)" || { echo "MODULE $m NOT CREATED"; rc=1; }
  else
    echo "NO SOURCE FOR MODULE $m"; rc=1
  fi
done
[ $rc -eq 0 ] || exit 1
ML=""
for m in $MODS; do ML="$ML $LIB/$m"; done
system "CRTPGM PGM($LIB/SEEU) MODULE($ML) ENTMOD($LIB/SEEU) ACTGRP(*NEW) STGMDL(*TERASPACE) DETAIL(*NONE) REPLACE(*YES) TEXT('SEEU - Source Entry Editor Utility')" || { echo "PROGRAM NOT CREATED"; exit 1; }
if [ $ALL -eq 1 ]; then
  if [ "$CC" = "*JOB" ]; then SCC=""; else SCC=" CCSID($CC)"; fi
  system "CRTSRCPF FILE($LIB/SEEUSRC) RCDLEN(240)$SCC TEXT('SEEU sources')" >/dev/null 2>&1
  cp1() {
    system "CPYFRMSTMF FROMSTMF('$D/$1') TOMBR('/QSYS.LIB/$LIB.LIB/SEEUSRC.FILE/$2.MBR') MBROPT(*REPLACE)" || { echo "COPY FAILED $1"; exit 1; }
    system "CHGPFM FILE($LIB/SEEUSRC) MBR($2) SRCTYPE($3) TEXT('$4')" >/dev/null
  }
  cp1 seeu.cmd SEEUCMD CMD 'SEEU - command'
  cp1 seeu.pnlgrp SEEUH PNLGRP 'SEEU - help panel group'
  system "CRTPNLGRP PNLGRP($LIB/SEEU) SRCFILE($LIB/SEEUSRC) SRCMBR(SEEUH) REPLACE(*YES)" || { echo "PANEL GROUP NOT CREATED"; exit 1; }
  system "CRTCMD CMD($LIB/SEEU) PGM(*LIBL/SEEU) SRCFILE($LIB/SEEUSRC) SRCMBR(SEEUCMD) HLPPNLGRP(*LIBL/SEEU) HLPID(*CMD) ALLOW(*INTERACT *IPGM *IREXX *IMOD) MAXPOS(2) REPLACE(*YES) TEXT('SEEU - Source Entry Editor Utility')" || { echo "COMMAND NOT CREATED"; exit 1; }
fi
echo "SEEU built in $LIB: ADDLIBLE $LIB, then SEEU SRCFILE(lib/file) SRCMBR(member) or SEEU STMF('/path/file')"
