**FREE
//=====================================================================
// SEEU module SEEUTAB - several sources open at the same time (tabs)
// (bound into program SEEU; shared declarations in seeu.rpgleinc)
//
// The active source lives in the globals (S, LN through pLN, the undo
// state in SEEUSYM). The other open sources wait in TV: their S (with
// pLN, nL, capL), undo state and caps setting. Switching saves the
// active one into its slot and loads the other one. The top row of the
// edit display shows the tabs; Enter (or a mouse click that sends
// Enter) on a tab, TAB n, OPEN, F22 on a /COPY and SEARCH switch.
// Requests are carried out by tabDo() after the key was processed, so
// that nothing works on a source that is no longer active.
//=====================================================================
ctl-opt nomain option(*srcstmt:*nodebugio) bnddir('QC2LE')
        stgmdl(*teraspace) alloc(*teraspace) ccsid(*char: *jobrun);
/copy seeu.rpgleinc

dcl-c MAXTAB 12;
dcl-c AWHTRI x'23';

dcl-ds TV qualified dim(12);
  ser int(10);               // serial number, never used again
  opener int(10);            // serial of the tab it was opened from
  used int(10);              // last activation (for eviction)
  caps ind;
  sv likeds(S_t);
  ud likeds(UD_t);
end-ds;
dcl-s tbN int(10);
dcl-s tbCur int(10);
dcl-s tbSer int(10);
dcl-s tbClock int(10);
// where the tabs are on the top row (for Enter / a click)
dcl-s tbC1 int(10) dim(12);
dcl-s tbC2 int(10) dim(12);
dcl-s tbLtC int(10);              // column of < (more tabs on the left)
dcl-s tbLtK int(10);              // and the tab it goes to
dcl-s tbGtC int(10);              // the same for >
dcl-s tbGtK int(10);

// a request, carried out by tabDo
dcl-ds RQ qualified inz;
  kind char(1);              // S switch, J jump back, O open
  ser int(10);
  key int(10);
  isIdx ind;
  isStmf ind;
  lib char(10);
  file char(10);
  mbr char(10);
  path varchar(512);
  find varchar(80);
  cmd ind;                   // asked on the SEEU==> line
end-ds;

//---------------------------------------------------------------------
dcl-proc tabInit export;
  tbN = 1;
  tbCur = 1;
  tbSer = 1;
  tbClock = 1;
  clear TV(1);
  TV(1).ser = 1;
  TV(1).used = 1;
  clear RQ;
end-proc;

dcl-proc tabCount export;
  dcl-pi *n int(10);
  end-pi;
  return tbN;
end-proc;

dcl-proc tabSerial export;
  dcl-pi *n int(10);
  end-pi;
  if tbCur < 1;
    return 0;
  endif;
  return TV(tbCur).ser;
end-proc;

dcl-proc tabIndex;
  dcl-pi *n int(10);
    ser int(10) const;
  end-pi;
  dcl-s k int(10);
  for k = 1 to tbN;
    if TV(k).ser = ser;
      return k;
    endif;
  endfor;
  return 0;
end-proc;

dcl-proc tabExists export;
  dcl-pi *n ind;
    ser int(10) const;
  end-pi;
  return tabIndex(ser) > 0;
end-proc;

//---------------------------------------------------------------------
// save the active source into its slot / make slot k the active one
//---------------------------------------------------------------------
dcl-proc ctxSave;
  S.pLN = pLN;
  S.nL = nL;
  S.capL = capL;
  TV(tbCur).sv = S;
  TV(tbCur).caps = D.caps;
  undoGet(TV(tbCur).ud);
end-proc;

dcl-proc ctxLoad;
  dcl-pi *n;
    k int(10) const;
  end-pi;
  S = TV(k).sv;
  pLN = S.pLN;
  nL = S.nL;
  capL = S.capL;
  D.caps = TV(k).caps;
  undoPut(TV(k).ud);
  tbCur = k;
  tbClock += 1;
  TV(k).used = tbClock;
  // what belongs to the previous source
  hlN = 0;
  hlTgt = 0;
  symReset();
  blkScan();
end-proc;

// the name of slot k on its tab
dcl-proc tabName;
  dcl-pi *n varchar(40);
    k int(10) const;
  end-pi;
  dcl-ds x likeds(S_t);
  dcl-s nm varchar(40);
  if k = tbCur;
    x = S;
  else;
    x = TV(k).sv;
  endif;
  if x.stmf;
    nm = sub(baseName(x.path): 1: 14);
  else;
    nm = %trim(x.mbr);
  endif;
  if x.changed;
    nm += '*';
  endif;
  return nm;
end-proc;

//---------------------------------------------------------------------
// the top row: the tabs, then mode and library/file of the active one
//---------------------------------------------------------------------
dcl-proc tabBar export;
  dcl-s rt varchar(80);
  dcl-s nm varchar(600);
  dcl-s lab varchar(40);
  dcl-s w int(10) dim(12);
  dcl-s avail int(10);
  dcl-s first int(10);
  dcl-s last int(10);
  dcl-s tot int(10);
  dcl-s k int(10);
  dcl-s col int(10);
  tbC1(*) = 0;
  tbC2(*) = 0;
  tbLtC = 0;
  tbGtC = 0;
  // right: Edit/Browse and where the active source is
  if S.stmf;
    nm = dirName(S.path);
  else;
    nm = %trim(S.lib) + '/' + %trim(S.file);
  endif;
  if %len(nm) > 22;
    nm = '...' + %subst(nm: %len(nm) - 18);
  endif;
  if S.browse;
    rt = 'Browse  ' + nm;
  else;
    rt = 'Edit  ' + nm;
  endif;
  avail = cols - %len(rt) - 4;
  // the widths: blank, number, name, blank, and the attribute byte
  for k = 1 to tbN;
    w(k) = %len(n2s(k)) + %len(tabName(k)) + 4;
  endfor;
  // as many tabs as fit, the active one always among them
  first = 1;
  last = tbN;
  tot = 0;
  for k = 1 to tbN;
    tot += w(k);
  endfor;
  dow tot > avail and first < last;
    if tbCur - first > last - tbCur;
      tot -= w(first);
      first += 1;
    else;
      tot -= w(last);
      last -= 1;
    endif;
  enddo;
  col = 2;
  if first > 1;
    sText(1: col: '<': ABLU);
    tbLtC = col;
    tbLtK = first - 1;
    col += 2;
  endif;
  for k = first to last;
    lab = ' ' + n2s(k) + ' ' + tabName(k) + ' ';
    if k = tbCur;
      sText(1: col: lab: AWHTRI);
    else;
      sText(1: col: lab: ABLU);
    endif;
    tbC1(k) = col;
    tbC2(k) = col + %len(lab) - 1;
    col += %len(lab) + 1;
  endfor;
  if last < tbN;
    sText(1: col: '>': ABLU);
    tbGtC = col;
    tbGtK = last + 1;
  endif;
  sText(1: cols - %len(rt): rt: AWHT);
end-proc;

// the serial of the tab at a column of the top row (0 = none)
dcl-proc tabAt export;
  dcl-pi *n int(10);
    col int(10) const;
  end-pi;
  dcl-s k int(10);
  for k = 1 to tbN;
    if tbC1(k) > 0 and col >= tbC1(k) - 1 and col <= tbC2(k);
      return TV(k).ser;
    endif;
  endfor;
  // < and >: the hidden tab next to them
  if tbLtC > 0 and col >= tbLtC - 1 and col <= tbLtC and tbLtK >= 1 and
     tbLtK <= tbN;
    return TV(tbLtK).ser;
  endif;
  if tbGtC > 0 and col >= tbGtC - 1 and col <= tbGtC and tbGtK >= 1 and
     tbGtK <= tbN;
    return TV(tbGtK).ser;
  endif;
  return 0;
end-proc;

//---------------------------------------------------------------------
// requests
//---------------------------------------------------------------------
dcl-proc tabReqSwitch export;
  dcl-pi *n;
    ser int(10) const;
  end-pi;
  clear RQ;
  RQ.kind = 'S';
  RQ.ser = ser;
end-proc;

dcl-proc tabReqJump export;
  dcl-pi *n;
    ser int(10) const;
    key int(10) const;
  end-pi;
  clear RQ;
  RQ.kind = 'J';
  RQ.ser = ser;
  RQ.key = key;
end-proc;

dcl-proc tabReqOpen export;
  dcl-pi *n;
    isStmf ind const;
    lib char(10) const;
    file char(10) const;
    mbr char(10) const;
    path varchar(512) const;
    pos int(10) const;
    isIdx ind const;
    find varchar(80) const;
  end-pi;
  clear RQ;
  RQ.kind = 'O';
  RQ.isStmf = isStmf;
  RQ.lib = lib;
  RQ.file = file;
  RQ.mbr = mbr;
  RQ.path = path;
  RQ.key = pos;
  RQ.isIdx = isIdx;
  RQ.find = find;
end-proc;

// position the active source: an index, or a sequence number (members)
// / a line number (stream files)
dcl-proc tabGoto;
  dcl-pi *n;
    key int(10) const;
    isIdx ind const;
  end-pi;
  dcl-s i int(10);
  if key <= 0;
    return;
  endif;
  if isIdx or S.stmf;
    i = %min(key: nL);
  else;
    i = findSeq(key);
  endif;
  gotoRec(i);
end-proc;

dcl-proc tabDo export;
  dcl-ds r likeds(RQ);
  dcl-s k int(10);
  if RQ.kind = ' ';
    return;
  endif;
  r = RQ;
  clear RQ;
  if S.isSub;
    msg = 'Leave the browse session first (F3).';
    return;
  endif;
  select;
  when r.kind = 'S' or r.kind = 'J';
    k = tabIndex(r.ser);
    if k = 0;
      msg = 'That source is not open any more.';
      return;
    endif;
    if k <> tbCur;
      ctxSave();
      ctxLoad(k);
    endif;
    if r.kind = 'J';
      tabGoto(r.key: *off);
      msg = 'Back in ' + tabName(k) + '.';
    else;
      msg = n2s(k) + ' ' + tabName(k) + ': ' + n2s(nL) + ' records.';
    endif;
  when r.kind = 'O';
    tabOpen(r);
  endsl;
end-proc;

//---------------------------------------------------------------------
// open a source in a new tab (or go to its tab when it is open)
//---------------------------------------------------------------------
dcl-proc tabOpen;
  dcl-pi *n;
    r likeds(RQ) const;
  end-pi;
  dcl-ds x likeds(S_t);
  dcl-ds blank likeds(UD_t) inz;
  dcl-s k int(10);
  dcl-s ev int(10);
  dcl-s prev int(10);
  dcl-s ok ind;
  dcl-s path varchar(512);
  dcl-s lib char(10);
  dcl-s nm varchar(600);
  dcl-s keep varchar(240);
  path = r.path;
  if r.isStmf and path <> '' and %subst(path: 1: 1) <> '/';
    if S.stmf;
      path = dirName(S.path) + '/' + path;
    elseif homeDir <> '';
      path = homeDir + '/' + path;
    endif;
  endif;
  lib = r.lib;
  if not r.isStmf;
    if lib = ' ' or lib = '*LIBL';
      lib = libOf('*LIBL': r.file);
      if lib = ' ';
        msg = 'File ' + %trim(r.file) + ' not found in the library list.';
        return;
      endif;
    endif;
  endif;
  // open already?
  for k = 1 to tbN;
    if k = tbCur;
      x = S;
    else;
      x = TV(k).sv;
    endif;
    if (r.isStmf and x.stmf and x.path = path) or
       (not r.isStmf and not x.stmf and x.lib = lib and
        x.file = r.file and x.mbr = r.mbr);
      if k <> tbCur;
        ctxSave();
        ctxLoad(k);
      endif;
      tabGoto(r.key: r.isIdx);
      findSet(r.find);
      if r.find = '';
        msg = n2s(k) + ' ' + tabName(k) + ' (already open).';
      endif;
      return;
    endif;
  endfor;
  // a free place: an unchanged source that was not used for longest
  if tbN >= MAXTAB;
    ev = 0;
    for k = 1 to tbN;
      if k <> tbCur and not TV(k).sv.changed and
         (ev = 0 or TV(k).used < TV(ev).used);
        ev = k;
      endif;
    endfor;
    if ev = 0;
      msg = n2s(MAXTAB) + ' sources are open and changed: save or ' +
            'close one first (F3).';
      return;
    endif;
    tabDrop(ev);
  endif;
  ctxSave();
  prev = tbCur;
  // a new, empty context (the old one is kept in its slot)
  undoPut(blank);
  if r.isStmf;
    nm = path;
  else;
    nm = %trim(lib) + '/' + %trim(r.file) + '(' + %trim(r.mbr) + ')';
  endif;
  keep = msg;
  ok = srcOpen(r.isStmf: path: lib: r.file: r.mbr: '2': '*SAME':
               '*BLANK');
  if ok and r.isStmf and S.isNew;
    msg = 'Stream file ' + path + ' not found.';
    ok = *off;
  endif;
  if ok and not r.isStmf and S.isNew;
    msg = 'Member ' + nm + ' not found.';
    unlockMbr();
    ok = *off;
  endif;
  if not ok;
    // back to where we were
    nm = msg;
    lnFreeAll();
    undoFree();
    ctxLoad(prev);
    msg = nm;
    return;
  endif;
  tbN += 1;
  tbSer += 1;
  clear TV(tbN);
  TV(tbN).ser = tbSer;
  TV(tbN).opener = TV(prev).ser;
  tbCur = tbN;
  tbClock += 1;
  TV(tbN).used = tbClock;
  hlN = 0;
  hlTgt = 0;
  symReset();
  blkScan();
  tabGoto(r.key: r.isIdx);
  findSet(r.find);
  // OPEN typed on the command line: the cursor stays there, as in SEU
  if r.cmd;
    S.csrCmd = *on;
  endif;
  if r.find <> '';
    msg = keep;
  elseif S.browse;
    msg = n2s(tbN) + ' ' + tabName(tbN) + ' opened for browse. ' + msg;
  else;
    msg = n2s(tbN) + ' ' + tabName(tbN) + ' opened: F3 closes it.';
  endif;
end-proc;

// the string of the search that opened a source: F16 finds the next
dcl-proc findSet;
  dcl-pi *n;
    f varchar(80) const;
  end-pi;
  dcl-s p int(10);
  if f <> '';
    FC.fstr = f;
    // the cursor on the string itself when it is on the screen
    if S.csrIdx >= 1 and S.csrIdx <= nL;
      p = %scan(up(f): up(lnGet(S.csrIdx)));
      if p >= S.left and p < S.left + W;
        S.csrCol = p;
      endif;
    endif;
  endif;
end-proc;

// close slot k that is not the active one (unchanged)
dcl-proc tabDrop;
  dcl-pi *n;
    k int(10) const;
  end-pi;
  dcl-s cur int(10);
  dcl-s j int(10);
  dcl-s keep varchar(240);
  keep = msg;
  cur = TV(tbCur).ser;
  ctxSave();
  ctxLoad(k);
  unlockMbr();
  lnFreeAll();
  undoFree();
  for j = k to tbN - 1;
    TV(j) = TV(j + 1);
  endfor;
  tbN -= 1;
  ctxLoad(tabIndex(cur));
  msg = keep;
end-proc;

//---------------------------------------------------------------------
// the active source ended (F3, CLOSE): the tab it was opened from, or
// the one used last, becomes active. *off when it was the last one.
//---------------------------------------------------------------------
dcl-proc tabClose export;
  dcl-pi *n ind;
  end-pi;
  dcl-s op int(10);
  dcl-s k int(10);
  dcl-s nx int(10);
  dcl-s keep varchar(240);
  dcl-s nm varchar(40);
  if tbN <= 1;
    return *off;
  endif;
  keep = msg;
  nm = tabName(tbCur);
  op = TV(tbCur).opener;
  unlockMbr();
  lnFreeAll();
  undoFree();
  for k = tbCur to tbN - 1;
    TV(k) = TV(k + 1);
  endfor;
  tbN -= 1;
  nx = tabIndex(op);
  if nx = 0;
    nx = 1;
    for k = 2 to tbN;
      if TV(k).used > TV(nx).used;
        nx = k;
      endif;
    endfor;
  endif;
  // ctxLoad saves nothing: the closed source is gone
  tbCur = nx;
  ctxLoad(nx);
  if keep <> '';
    msg = keep;
  else;
    msg = nm + ' closed.';
  endif;
  return *on;
end-proc;

//---------------------------------------------------------------------
// SEEU ends with sources still open in other tabs (an error): their
// member locks are job locks and would outlive the program, so they
// are released here; changed ones are written to recovery files.
// Returns the number of recovery files written.
//---------------------------------------------------------------------
dcl-proc tabEndOthers export;
  dcl-pi *n int(10);
  end-pi;
  dcl-s cur int(10);
  dcl-s k int(10);
  dcl-s n int(10);
  if tbN <= 1;
    return 0;
  endif;
  cur = tbCur;
  monitor;
    ctxSave();
  on-error;
  endmon;
  for k = 1 to tbN;
    if k <> cur;
      monitor;
        S = TV(k).sv;
        pLN = S.pLN;
        nL = S.nL;
        capL = S.capL;
        unlockMbr();
        if S.changed and writeTmpStmf('/tmp/SEEU_' + %trim(userName) +
           '_recover_' + n2s(k) + '.txt');
          n += 1;
        endif;
        lnFreeAll();
      on-error;
      endmon;
    endif;
  endfor;
  // the active source stays for the caller
  S = TV(cur).sv;
  pLN = S.pLN;
  nL = S.nL;
  capL = S.capL;
  TV(1) = TV(cur);
  tbN = 1;
  tbCur = 1;
  return n;
end-proc;

//---------------------------------------------------------------------
// OPEN source | TAB [n | + | - | name] | TABS
//---------------------------------------------------------------------
dcl-proc tabCmd export;
  dcl-pi *n;
    verb varchar(10) const;
    arg1 varchar(512) const;
    arg2 varchar(512) const;
  end-pi;
  dcl-s a varchar(512);
  dcl-s u varchar(512);
  dcl-s k int(10);
  dcl-s n int(10);
  dcl-s p int(10);
  dcl-s q int(10);
  dcl-s lib char(10);
  dcl-s fil char(10);
  dcl-s mbr char(10);
  dcl-s pick int(10);
  a = %trim(arg1);
  u = up(a);
  if verb = 'TAB' or verb = 'TABS';
    if a = '' or verb = 'TABS';
      // the list of the open sources
      plClear();
      for k = 1 to tbN;
        if k = tbCur;
          plAdd(rjust(n2s(k): 2) + '  ' + padR(tabName(k): 16) + ' ' +
                tabWhere(k): k: '': AWHT);
        else;
          plAdd(rjust(n2s(k): 2) + '  ' + padR(tabName(k): 16) + ' ' +
                tabWhere(k): k);
        endif;
      endfor;
      pick = popList(' Open sources (' + n2s(tbN) + ') ':
                     'Enter=Go to  F1=Help  F12=Close': *on: 'SEEU/TABS');
      if pick > 0;
        tabReqSwitch(TV(pick).ser);
      endif;
      return;
    endif;
    if a = '+';
      n = %rem(tbCur: tbN) + 1;
    elseif a = '-';
      n = tbCur - 1;
      if n < 1;
        n = tbN;
      endif;
    elseif %check(DIGITS: a) = 0;
      n = toInt(a: 0);
    else;
      n = 0;
      for k = 1 to tbN;
        if up(%trimr(tabName(k): '*')) = u;
          n = k;
        endif;
      endfor;
    endif;
    if n < 1 or n > tbN;
      msg = 'There is no tab ' + a + ': TAB lists the open sources.';
      return;
    endif;
    tabReqSwitch(TV(n).ser);
    return;
  endif;
  // OPEN
  if a = '';
    msg = 'Type OPEN and a member (mbr, file(mbr), lib/file(mbr)) or a ' +
          'stream file.';
    return;
  endif;
  if %subst(a: 1: 1) = '/' or %scan('.': a) > 0 or
     (S.stmf and %scan('(': a) = 0);
    tabReqOpen(*on: ' ': ' ': ' ': a: 0: *off: '');
    RQ.cmd = *on;
    return;
  endif;
  lib = '*LIBL';
  fil = S.file;
  if S.stmf;
    fil = 'QRPGLESRC';
  else;
    lib = S.lib;
  endif;
  p = %scan('(': u);
  if p > 0;
    q = %scan(')': u: p);
    if q = 0;
      q = %len(u) + 1;
    endif;
    mbr = %subst(u: p + 1: q - p - 1);
    u = %subst(u: 1: p - 1);
    k = %scan('/': u);
    if k > 0;
      lib = %subst(u: 1: k - 1);
      fil = %subst(u: k + 1);
    else;
      lib = '*LIBL';
      fil = u;
    endif;
  else;
    mbr = u;
  endif;
  tabReqOpen(*off: lib: fil: mbr: '': 0: *off: '');
  RQ.cmd = *on;
end-proc;

dcl-proc tabWhere;
  dcl-pi *n varchar(512);
    k int(10) const;
  end-pi;
  dcl-ds x likeds(S_t);
  if k = tbCur;
    x = S;
  else;
    x = TV(k).sv;
  endif;
  if x.stmf;
    return x.path;
  endif;
  return %trim(x.lib) + '/' + %trim(x.file) + '(' + %trim(x.mbr) + ')';
end-proc;
