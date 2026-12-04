**FREE
//=====================================================================
// SEEU module SEEU - main procedure and edit loop
// (bound into program SEEU; shared declarations in seeu.rpgleinc)
//=====================================================================
// SEEU - Source Entry Editor Utility
//
// A full-screen 5250 editor for source physical file members and IFS
// stream files, modelled on SEU (ADTS SEU User's Guide SC09-2605):
//   - SEEU==> commands FIND, CHANGE, TOP, BOTTOM, SAVE, FILE, CANCEL,
//     SET, HIDE, plus VERIFY, CHECK, RESEQ
//   - line commands A B C CC CR CCR D DD I IP IF IS M MM O OO RP RPP
//     L LL R RR LT LLT RT RRT X XX SF SL W F COLS P S, n, +n, -n
//   - prompts for RPG IV, RPG III and DDS specifications (F4)
//   - syntax checking when a record is added or changed: RPG IV fixed
//     and free form, RPG III, and CL / CMD / binder source through
//     the command analyzer (QCAPCMD), as SEU does
//   - full compiler check (F7 = Verify) through the compiler events
//     file, errors shown on their records
// Screen I/O through the Dynamic Screen Manager (QSNAPI): no display
// file; 24x80 (*DS3) and 27x132 (*DS4) displays.
//
// Copyright (c) 2026 cesco - MIT licence
//=====================================================================
ctl-opt main(SEEU) option(*srcstmt:*nodebugio) bnddir('QC2LE')
        stgmdl(*teraspace) alloc(*teraspace) ccsid(*char: *jobrun);
/define SEEU_OWNER
/copy seeu.rpgleinc

//--- declarations used only in this module --------------------------
dcl-c MAXHIST 20;
dcl-c VERSION '1.4.6';
dcl-c APRINT x'F6';
dcl-c ACLEAR x'BD';
dcl-c AF2 x'32';
dcl-c AF6 x'36';
dcl-c AF7 x'37';
dcl-c AF8 x'38';
dcl-c AF10 x'3A';
dcl-c AF13 x'B1';
dcl-c AF14 x'B2';
dcl-c AF15 x'B3';
dcl-c AF18 x'B6';
dcl-c AF19 x'B7';
dcl-c AF20 x'B8';
dcl-c AF21 x'B9';
dcl-c AF24 x'BC';
dcl-pr QMHSNDPM extpgm('QMHSNDPM');
  msgid char(7) const;
  msgf char(20) const;
  dta char(512) const options(*varsize);
  dtalen int(10) const;
  mtype char(10) const;
  stk char(10) const;
  stkctr int(10) const;
  key char(4);
  err likeds(ErrX_t);
end-pr;
dcl-pr QUSRJOBI extpgm('QUSRJOBI');
  rcv char(1024) options(*varsize);
  len int(10) const;
  fmt char(8) const;
  qjob char(26) const;
  ijob char(16) const;
  err likeds(ErrX_t);
end-pr;
dcl-s hist varchar(160) dim(20);
dcl-s nHist int(10);
dcl-s histPos int(10);

//=====================================================================
// input of the edit display
//=====================================================================
dcl-proc addHist;
  dcl-pi *n;
    c varchar(160) const;
  end-pi;
  dcl-s k int(10);
  if nHist > 0 and hist(1) = c;
    histPos = 0;
    return;
  endif;
  if nHist < MAXHIST;
    nHist += 1;
  endif;
  for k = nHist downto 2;
    hist(k) = hist(k - 1);
  endfor;
  hist(1) = c;
  histPos = 0;
end-proc;

// F5: temporary lines, pending commands and exclusions go away
dcl-proc refresh;
  dcl-s i int(10);
  for i = nL downto 1;
    if LN(i).kind = 'I' or LN(i).kind = 'J' or LN(i).kind = 'F';
      lnDel(i: 1);
    else;
      LN(i).lcmd = ' ';
      LN(i).excl = ' ';
      LN(i).flag = ' ';
    endif;
  endfor;
  S.bodCmd = ' ';
  S.eodCmd = ' ';
  S.cancelAsk = *off;
  cmdPre = '';
  clipClear('U');
end-proc;

dcl-proc helpEdit;
  dcl-s ctx varchar(32);
  ctx = 'SEEU/EDIT';
  if cRow = 1 and tabCount() > 1;
    ctx = 'SEEU/TABS';
  elseif cRow = 2;
    ctx = 'SEEU/EDIT/CMDLINE';
  elseif cRow >= dTop and cRow < dTop + dRows;
    if cCol <= 8;
      ctx = 'SEEU/EDIT/SEQ';
    else;
      ctx = 'SEEU/EDIT/DATA';
    endif;
  elseif not D.full and cRow >= rows - 2 and cRow < rows;
    ctx = 'SEEU/EDIT/FKEYS';
  elseif cRow = 3;
    ctx = 'SEEU/EDIT/FMT';
  endif;
  help('SEEU/EDIT SEEU/EDIT/CMDLINE SEEU/EDIT/FMT SEEU/EDIT/SEQ ' +
       'SEEU/EDIT/DATA SEEU/EDIT/FKEYS SEEU/LINECMDS SEEU/SEUCMDS ' +
       'SEEU/SYNTAX SEEU/VERIFY SEEU/STMFNOTES SEEU/FREEFORM ' +
       'SEEU/OUTLINE SEEU/UNDO SEEU/SYMBOL SEEU/COPYMBR SEEU/COMPLETE ' +
       'SEEU/LINT SEEU/TABS SEEU/SEARCH': ctx);
end-proc;

dcl-proc firstShown;
  dcl-pi *n int(10);
  end-pi;
  dcl-s r int(10);
  for r = 1 to dRows;
    if rKind(r) = 'D';
      return rIdx(r);
    endif;
  endfor;
  return -1;
end-proc;

dcl-proc editInput;
  dcl-s k int(10);
  dcl-s r int(10);
  dcl-s row int(10);
  dcl-s i int(10);
  dcl-s p int(10);
  dcl-s curIdx int(10);
  dcl-s curCol int(10);
  dcl-s contI int(10);
  dcl-s col int(10);
  dcl-s fl int(10);
  dcl-s cmd varchar(160);
  dcl-s seqIn char(7) dim(30);
  dcl-s seqSet ind dim(30);
  dcl-s old varchar(4096);
  dcl-s nw varchar(4096);
  dcl-s c2 varchar(4096);
  dcl-s wasCancel ind;
  dcl-s code varchar(4);
  dcl-s fi int(10);
  dcl-s fcl int(10);
  dcl-s curTyped ind;
  dcl-s anySeq ind;
  dcl-s newDone ind;
  dcl-s endedAt int(10);
  msg = '';
  endedAt = 0;
  cmdPre = '';
  // the bright group of F18 lasts until the next key
  hlN = 0;
  hlTgt = 0;
  wasCancel = S.cancelAsk;
  S.cancelAsk = *off;
  curIdx = -1;
  curCol = 0;
  S.csrCmd = *off;
  if cRow >= dTop and cRow < dTop + dRows;
    r = cRow - dTop + 1;
    curIdx = rIdx(r);
    if cCol >= 10 and rKind(r) = 'D';
      curCol = S.left + cCol - 10;
    endif;
  elseif cRow = 2;
    S.csrCmd = *on;
  endif;
  S.csrIdx = curIdx;
  S.csrCol = curCol;
  // Enter (or a mouse click that sends Enter) on a tab of the top row
  if cRow = 1 and aid = AENTER and tabCount() > 1 and tabAt(cCol) > 0;
    tabReqSwitch(tabAt(cCol));
  endif;
  if aid = AF5 or aid = ACLEAR;
    refresh();
    return;
  endif;
  if aid = AHELP or aid = AF1;
    helpEdit();
    return;
  endif;
  // the fields that were typed into
  cmd = '';
  for r = 1 to 30;
    seqSet(r) = *off;
  endfor;
  for k = 1 to fN;
    row = fRow(k);
    if row = 2 and fCol(k) >= 8 and fCol(k) <= 10;
      cmd = %trim(fDta(k));
      iter;
    endif;
    if row < dTop or row >= dTop + dRows;
      iter;
    endif;
    r = row - dTop + 1;
    if fCol(k) <= 3;
      seqIn(r) = fDta(k);
      seqSet(r) = *on;
      iter;
    endif;
    if fCol(k) >= 9 and fCol(k) <= 11 and rKind(r) = 'D' and not S.browse;
      i = rIdx(r);
      if i < 1 or i > nL;
        iter;
      endif;
      old = lnGet(i);
      fl = rLen(r);
      nw = sub(old: 1: S.left - 1) + padR(fDta(k): fl);
      if %len(old) > S.left + fl - 1;
        nw += %subst(old: S.left + fl);
      endif;
      if LN(i).kind = 'I' or LN(i).kind = 'J';
        lnSet(i: nw);
        touch(i);
        LN(i).flag = 'K';
      elseif %trimr(nw) <> %trimr(old);
        lnSet(i: nw);
        touch(i);
        LN(i).flag = 'K';
      endif;
    endif;
  endfor;
  // was the record under the cursor typed into?
  curTyped = curIdx >= 1 and curIdx <= nL and LN(curIdx).flag = 'K';
  anySeq = *off;
  for r = 1 to dRows;
    if seqSet(r);
      anySeq = *on;
    endif;
  endfor;
  // inserted lines: typed ones become records, the others go away
  contI = 0;
  for i = nL downto 1;
    if LN(i).kind = 'I' or LN(i).kind = 'J';
      if LN(i).flag = 'K';
        if LN(i).kind = 'I' and contI = 0;
          contI = i;
        endif;
        LN(i).kind = ' ';
      else;
        lnDel(i: 1);
        if contI > i;
          contI -= 1;
        endif;
        if curIdx > i;
          curIdx -= 1;
        elseif curIdx = i;
          curIdx = -1;
          endedAt = i - 1;
        endif;
      endif;
    endif;
  endfor;
  // ENDIF, ELSE, WHEN... typed go under the start of their block
  autoDedent();
  syntaxMarked();
  // Enter in free-form code opens a new line, like RDi
  newDone = *off;
  if aid = AENTER and cmd = '' and not anySeq and D.enter = 'N' and
     curIdx >= 1 and curCol >= 1;
    newDone = enterLine(curIdx: curCol: curTyped);
    if newDone;
      contI = 0;
    endif;
  endif;
  // Enter on a new empty record ends the typing: the cursor goes to the
  // end of the record before it, so that one more Enter opens a new
  // line again and never splits the record below
  if aid = AENTER and cmd = '' and not anySeq and D.enter = 'N' and
     endedAt >= 1 and endedAt <= nL and freeCtx(endedAt);
    S.csrIdx = endedAt;
    S.csrCol = %len(%trimr(lnGet(endedAt))) + 1;
    contI = 0;
  endif;
  // insert goes on below the record just typed; like SEU it stops on a
  // record with a syntax error and leaves the cursor there
  if contI > 0 and aid = AENTER and cmd = '' and lnMsg(contI) <> '';
    S.csrIdx = contI;
    S.csrCol = S.left;
    contI = 0;
  endif;
  if contI > 0 and aid = AENTER and cmd = '';
    col = S.left;
    ffNow = isFF();
    if S.lang = 'TXT' or S.lang = 'SQL' or S.lang = 'CLE' or
       S.lang = 'CLP' or S.lang = 'CMD' or S.lang = 'BND' or ffNow or
       (S.lang = 'R4' and r4Kind(contI: ffNow: c2) = 'F');
      p = %check(' ': lnGet(contI));
      if p > 0;
        col = p;
      endif;
    endif;
    insTemp(contI + 1: 1: 'I': '');
    S.csrIdx = contI + 1;
    S.csrCol = col;
    if col < S.left or col > S.left + W - 1;
      S.csrCol = S.left;
    endif;
    fi = firstShown();
    if contI + 1 >= advance(S.top: dRows);
      S.top = advance(S.top: 1);
    endif;
  endif;
  // line commands
  for r = 1 to dRows;
    if seqSet(r);
      seqCmd(r: seqIn(r));
    endif;
  endfor;
  runLineCmds();
  if fmtSelIdx > 0;
    code = selectFmt(fmtCode(fmtSelIdx));
    if code <> '';
      insFmt(fmtSelIdx: code);
    endif;
    fmtSelIdx = 0;
  endif;
  if promptIdx > 0;
    promptLine(promptIdx: promptFmt);
    promptIdx = 0;
  endif;
  if ipIdx > 0;
    promptInsert(ipIdx: ipFmt);
    ipIdx = 0;
  endif;
  // SEU command
  fi = curIdx;
  fcl = curCol;
  if fi < 1;
    fi = S.top;
    fcl = 0;
  endif;
  if cmd <> '';
    addHist(cmd);
    seuCmd(cmd: fi: fcl);
    if done;
      return;
    endif;
  endif;
  if wasCancel and aid = AENTER and cmd = '';
    done = *on;
    return;
  endif;
  // function keys
  select;
  when aid = AENTER;
  when aid = AF3 or aid = AF12;
    // a browse session has nothing to save: like SEU it ends at once
    if S.isSub or S.browse or (tabCount() > 1 and not S.changed);
      done = *on;
    elseif exitPanel();
      done = *on;
    endif;
  when aid = AF2;
    doUndo(*off: 1);
  when aid = AF22;
    if S.csrCmd or curIdx < 1;
      jumpBack();
    else;
      symKey(curIdx: %max(curCol: 1));
    endif;
  when aid = AF4 and curCol >= 1 and freeCode(curIdx) and
       LN(curIdx).kind = ' ';
    complete(curIdx: curCol);
  when aid = AF4;
    if curIdx >= 1 and curIdx <= nL and LN(curIdx).kind <> 'F';
      promptLine(curIdx: '');
    else;
      msg = 'Put the cursor on a record to prompt it.';
    endif;
  when aid = AF6;
    outline();
  when aid = AF18;
    doMatch(curIdx);
  when aid = AF7;
    compilePanel(' ');
  when aid = AF8;
    doFind('*ERR': 'N': fi: fcl);
  when aid = AF9;
    if nHist > 0;
      histPos += 1;
      if histPos > nHist;
        histPos = 1;
      endif;
      cmdPre = hist(histPos);
      S.csrCmd = *on;
    endif;
  when aid = AF10;
    if cRow = 2;
      S.csrCmd = *off;
      S.csrIdx = firstShown();
      S.csrCol = S.left;
    else;
      S.csrCmd = *on;
    endif;
  when aid = AF11;
    S.showDate = not S.showDate;
  when aid = AF13;
    defaultsPanel();
  when aid = AF14;
    findPanel(fi: fcl);
  when aid = AF15;
    if S.isSub;
      msg = 'Browse/Copy is not available inside a browse session.';
    else;
      browseCopyPanel();
    endif;
  when aid = AF16;
    if FC.occ = '3';
      doFind(FC.fstr: 'P': fi: fcl);
    else;
      doFind(FC.fstr: 'N': fi: fcl);
    endif;
  when aid = AF17;
    if FC.occ = '2';
      doChange(FC.fstr: FC.cstr: 'A': fi: fcl);
    elseif FC.occ = '3';
      doChange(FC.fstr: FC.cstr: 'P': fi: fcl);
    else;
      doChange(FC.fstr: FC.cstr: 'N': fi: fcl);
    endif;
  when aid = AF19;
    doShift(*off: curCol);
  when aid = AF20;
    doShift(*on: curCol);
  when aid = AF21;
    sysCmd();
  when aid = AF23;
    if curIdx >= 1 and curIdx <= nL and LN(curIdx).kind <> 'F';
      code = selectFmt(fmtCode(curIdx));
      if code <> '';
        promptLine(curIdx: code);
      endif;
    else;
      msg = 'Put the cursor on a record to select its prompt.';
    endif;
  when aid = AF24;
    keySet += 1;
    if keySet >= nKeySets();
      keySet = 0;
    endif;
  when aid = APGDN;
    doRoll(*on: curIdx);
    S.csrIdx = -1;
  when aid = APGUP;
    doRoll(*off: curIdx);
    S.csrIdx = -1;
  when aid = APRINT;
  other;
    msg = 'Function key not allowed.';
  endsl;
end-proc;

dcl-proc editLoop export;
  dow not done;
    editRender(cmdPre);
    sGo();
    editInput();
    undoCommit();
    // another tab asked for (click on the tab row, TAB, OPEN, F22...)
    tabDo();
    // the source of this tab ended: the next tab, unless it was the last
    if done and not S.isSub and tabCount() > 1;
      if tabClose();
        done = *off;
      endif;
    endif;
  enddo;
end-proc;

//=====================================================================
// start
//=====================================================================
dcl-proc sndEsc export;
  dcl-pi *n;
    t varchar(400) const;
  end-pi;
  dcl-s k char(4);
  dcl-s d char(512);
  dcl-s l int(10);
  // CPF9898 adds the final period itself
  l = %len(t);
  if l > 1 and %subst(t: l: 1) = '.';
    l -= 1;
  endif;
  d = %subst(t: 1: l);
  ErrX.prov = 256;
  QMHSNDPM('CPF9898': 'QCPFMSG   *LIBL': d: l: '*ESCAPE':
           '*PGMBDY': 1: k: ErrX);
end-proc;

dcl-proc sndInfo export;
  dcl-pi *n;
    t varchar(400) const;
  end-pi;
  dcl-s k char(4);
  dcl-s d char(512);
  dcl-s l int(10);
  // CPF9898 adds the final period itself
  l = %len(t);
  if l > 1 and %subst(t: l: 1) = '.';
    l -= 1;
  endif;
  d = %subst(t: 1: l);
  ErrX.prov = 256;
  QMHSNDPM('CPF9898': 'QCPFMSG   *LIBL': d: l: '*INFO':
           '*PGMBDY': 1: k: ErrX);
end-proc;

dcl-proc dftType;
  dcl-pi *n char(10);
    file char(10) const;
  end-pi;
  select;
  when file = 'QRPGLESRC';
    return 'RPGLE';
  when file = 'QSQLRPGLESRC' or file = 'QSQLRPGSRC';
    return 'SQLRPGLE';
  when file = 'QRPGSRC';
    return 'RPG';
  when file = 'QCLSRC' or file = 'QCLLESRC';
    return 'CLLE';
  when file = 'QCMDSRC';
    return 'CMD';
  when file = 'QDDSSRC' or file = 'QPFSRC';
    return 'PF';
  when file = 'QLFSRC';
    return 'LF';
  when file = 'QDSPFSRC';
    return 'DSPF';
  when file = 'QSQLSRC';
    return 'SQL';
  when file = 'QSRVSRC';
    return 'BND';
  when file = 'QPNLSRC';
    return 'PNLGRP';
  endsl;
  return 'TXT';
end-proc;

dcl-proc extType export;
  dcl-pi *n char(10);
    path varchar(512) const;
  end-pi;
  dcl-s b varchar(512);
  dcl-s i int(10);
  dcl-s e varchar(20);
  b = baseName(path);
  e = '';
  for i = %len(b) downto 1;
    if %subst(b: i: 1) = '.';
      if i < %len(b);
        e = up(%subst(b: i + 1: %min(%len(b) - i: 20)));
      endif;
      leave;
    endif;
  endfor;
  select;
  when e = 'RPGLE' or e = 'SQLRPGLE' or e = 'RPGLEINC' or e = 'CLLE' or
       e = 'CLP' or e = 'CMD' or e = 'BND' or e = 'PF' or e = 'LF' or
       e = 'DSPF' or e = 'PRTF' or e = 'SQL' or e = 'RPG' or e = 'SQLRPG';
    return e;
  when e = 'RPGINC' or e = 'INC';
    return 'RPGLEINC';
  when e = 'CL';
    return 'CLLE';
  when e = 'PNLGRP';
    return 'PNLGRP';
  endsl;
  return 'TXT';
end-proc;

//=====================================================================
// open a source into the active context (S, LN): the first one, and
// the ones opened in further tabs. On failure msg says why.
//=====================================================================
dcl-proc srcOpen export;
  dcl-pi *n ind;
    isStmf ind const;
    path varchar(512) const;
    lib char(10) const;
    file char(10) const;
    mbr char(10) const;
    opt char(1) const;
    typIn char(10) const;
    textIn char(50) const;
  end-pi;
  dcl-s l char(10);
  dcl-s f char(10);
  dcl-s m char(10);
  dcl-s typ char(10);
  dcl-s txt char(50);
  dcl-s exists ind;
  dcl-s smsg varchar(240);
  clear S;
  pLN = *null;
  nL = 0;
  capL = 0;
  S.left = 1;
  S.browse = (opt = '5');
  msg = '';
  smsg = '';

  if isStmf;
    // a stream file
    S.stmf = *on;
    S.path = %trim(path);
    if %subst(S.path: 1: 1) <> '/';
      if homeDir <> '';
        S.path = homeDir + '/' + S.path;
      else;
        S.path = '/' + S.path;
      endif;
    endif;
    S.srcType = extType(S.path);
    if typIn <> '*SAME' and typIn <> '*DFT' and typIn <> ' ';
      S.srcType = typIn;
    endif;
    S.maxLen = MAXT;
    if not loadStmf();
      return *off;
    endif;
    if S.isNew and S.browse;
      msg = 'Stream file ' + S.path + ' not found.';
      return *off;
    endif;
  else;
    // a member
    l = lib;
    f = file;
    m = mbr;
    if l = ' ';
      l = '*LIBL';
    endif;
    S.lib = libOf(l: f);
    if S.lib = ' ';
      msg = 'File ' + %trim(f) + ' not found in ' + %trim(l) + '.';
      return *off;
    endif;
    S.file = f;
    S.mbr = m;
    if not fileInfo(S.lib: S.file: S.maxLen: S.fccsid);
      msg = 'File ' + %trim(S.lib) + '/' + %trim(S.file) +
             ' is not a source physical file.';
      return *off;
    endif;
    exists = mbrInfo(S.lib: S.file: S.mbr: typ: txt);
    if exists;
      S.srcType = typ;
      S.text = txt;
    else;
      if S.browse;
        msg = 'Member ' + %trim(S.mbr) + ' not found in ' + %trim(S.lib) +
               '/' + %trim(S.file) + '.';
        return *off;
      endif;
      S.isNew = *on;
      S.srcType = dftType(S.file);
    endif;
    if typIn <> '*SAME' and typIn <> '*DFT' and typIn <> ' ';
      if typIn <> S.srcType;
        S.srcType = typIn;
        S.changed = *on;
      endif;
    endif;
    if textIn <> '*BLANK' and textIn <> '*SAME' and textIn <> ' ';
      if textIn <> S.text;
        S.text = textIn;
        S.changed = *on;
      endif;
    endif;
    if S.maxLen > MAXT;
      S.browse = *on;
      smsg = 'Records are longer than ' + n2s(MAXT) +
             ' characters: browse only.';
    endif;
    if not S.browse and exists and not lockMbr();
      S.browse = *on;
      smsg = 'Member ' + %trim(S.mbr) + ' is in use by another job: ' +
             'browse only.';
    endif;
    if exists and not loadMember();
      unlockMbr();
      return *off;
    endif;
  endif;
  S.lang = langOf(S.srcType);
  D.caps = capsDefault(S.lang);
  if msg = '';
    msg = smsg;
  endif;
  if msg = '' and S.isNew;
    msg = 'New source: type the records and press Enter; F3 saves.';
  elseif msg = '';
    msg = 'SEEU ' + VERSION + ' - ' + n2s(nL) + ' records.';
  endif;

  S.top = 0;
  S.csrIdx = 1;
  S.csrCol = 1;
  if nL = 0 and not S.browse;
    insTemp(1: 1: 'I': '');
  endif;
  undoReset();
  return *on;
end-proc;

dcl-proc SEEU;
  dcl-pi *n;
    pFile char(20) const options(*nopass);
    pMbr char(10) const options(*nopass);
    pType char(10) const options(*nopass);
    pOpt char(1) const options(*nopass);
    pText char(50) const options(*nopass);
    pStmf varchar(512) const options(*nopass);
    pDsp char(4) const options(*nopass);
  end-pi;
  dcl-s f char(10);
  dcl-s l char(10);
  dcl-s m char(10);
  dcl-s typ char(10);
  dcl-s txt char(50);
  dcl-s stm varchar(512);
  dcl-s dsp char(4);
  dcl-s opt char(1);
  dcl-s typIn char(10);
  dcl-s textIn char(50);
  dcl-s exists ind;
  dcl-s p int(10);
  dcl-s jb char(400);
  dcl-s jc int(10) based(pJc);
  dcl-s pJc pointer;
  dcl-s smsg varchar(240);
  dcl-s nRec int(10);

  ccsInit();
  today = ymdToday();
  pgmLib = PSDS.lib;
  userName = PSDS.user;
  ErrX.prov = 256;
  monitor;
    QUSRJOBI(jb: 400: 'JOBI0400': '*': ' ': ErrX);
    if ErrX.avail = 0;
      pJc = %addr(jb) + 372;
      jobCcsid = jc;
      if jobCcsid <= 0 or jobCcsid = 65535;
        jobCcsid = 37;
      endif;
    endif;
  on-error;
    jobCcsid = 37;
  endmon;
  homeDir = '/home/' + %trim(userName);
  if ifsAccess(homeDir: 0) <> 0;
    homeDir = '';
  endif;
  rcLoad();

  // parameters
  f = '*PRV';
  l = ' ';
  m = '*PRV';
  typIn = '*SAME';
  opt = '2';
  textIn = '*BLANK';
  stm = '*NONE';
  dsp = '*DFT';
  if %parms >= 1;
    f = %subst(pFile: 1: 10);
    l = %subst(pFile: 11: 10);
  endif;
  if %parms >= 2;
    m = pMbr;
  endif;
  if %parms >= 3;
    typIn = pType;
  endif;
  if %parms >= 4;
    opt = pOpt;
  endif;
  if %parms >= 5;
    textIn = pText;
  endif;
  if %parms >= 6;
    stm = %trim(pStmf);
  endif;
  if %parms >= 7;
    dsp = pDsp;
  endif;
  if stm = '';
    stm = '*NONE';
  endif;
  if up(stm) = '*NONE' and f = '*PRV' and up(prvFile) = '*STMF' and
     prvStmf <> '' and (m = '*PRV' or m = ' ');
    stm = prvStmf;
  endif;
  if up(stm) = '*NONE';
    // a member
    if f = '*PRV';
      p = %scan('/': prvFile);
      if up(prvFile) = '*STMF' or p < 2;
        sndEsc('There is no previous member: give SRCFILE and SRCMBR.');
        return;
      endif;
      l = %subst(prvFile: 1: p - 1);
      f = %subst(prvFile: p + 1);
    endif;
    if m = '*PRV' or m = ' ';
      if prvMbr = ' ';
        sndEsc('There is no previous member: give SRCMBR.');
        return;
      endif;
      m = prvMbr;
    endif;
  endif;
  if not srcOpen(up(stm) <> '*NONE': stm: l: f: m: opt: typIn: textIn);
    sndEsc(msg);
    return;
  endif;

  // the display
  monitor;
    scrInit();
  on-error;
    unlockMbr();
    sndEsc('SEEU needs a 5250 display: ' + PSDS.excId + '.');
    return;
  endmon;
  if dsp = '*DS3';
    setMode('3');
  elseif dsp = '*DS4';
    setMode('4');
  elseif D.dsp = '*DS3';
    setMode('3');
  else;
    setMode('4');
  endif;
  done = *off;
  tabInit();
  monitor;
    editLoop();
  on-error;
    // the other open sources: locks released, changes kept in files
    nRec = tabEndOthers();
    // keep what was typed
    if S.changed;
      if writeTmpStmf('/tmp/SEEU_' + %trim(userName) + '_recover.txt');
        smsg = 'SEEU ended with an error (' + PSDS.excId + '); the records ' +
               'were written to /tmp/SEEU_' + %trim(userName) +
               '_recover.txt.';
      else;
        smsg = 'SEEU ended with an error (' + PSDS.excId + ').';
      endif;
    else;
      smsg = 'SEEU ended with an error (' + PSDS.excId + ').';
    endif;
    if nRec > 0;
      smsg += ' ' + n2s(nRec) + ' other changed source(s) written to ' +
              '/tmp/SEEU_' + %trim(userName) + '_recover_n.txt.';
    endif;
  endmon;
  tabEndOthers();
  if S.stmf;
    prvFile = '*STMF';
    prvStmf = S.path;
  else;
    prvFile = %trim(S.lib) + '/' + %trim(S.file);
    prvMbr = S.mbr;
  endif;
  rcSave();
  unlockMbr();
  lnFreeAll();
  undoFree();
  clipClear('K');
  clipClear('U');
  scrEnd();
  if smsg <> '' and %scan('ended with an error': smsg) > 0;
    sndInfo(smsg);
  elseif %scan(' saved in ': msg) > 0 or
         (%scan('Stream file ': msg) = 1 and %scan(' saved.': msg) > 0);
    // like SEU, say on the command line that the member was changed
    sndInfo(msg);
  endif;
on-exit;
  // also after a cancelled request (System Request 2): member locks are
  // job locks, none may stay behind
  monitor;
    tabEndOthers();
    unlockMbr();
  on-error;
  endmon;
end-proc;
