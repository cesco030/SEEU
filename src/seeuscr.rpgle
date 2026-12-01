**FREE
//=====================================================================
// SEEU module SEEUSCR - screen output through QSNAPI
// (bound into program SEEU; shared declarations in seeu.rpgleinc)
//=====================================================================
ctl-opt nomain option(*srcstmt:*nodebugio) bnddir('QC2LE')
        stgmdl(*teraspace) alloc(*teraspace) ccsid(*char: *jobrun);
/copy seeu.rpgleinc

//--- declarations used only in this module --------------------------
dcl-c ANONE x'00';

//--- prototypes: Dynamic Screen Manager (OS linkage: by reference) ---
dcl-pr QsnCrtCmdBuf int(10) extproc('QsnCrtCmdBuf');
  initSize int(10) const;
  incr int(10) const;
  maxSize int(10) const;
  handle int(10) options(*omit);
  err likeds(ErrC_t) options(*omit);
end-pr;
dcl-pr QsnCrtInpBuf int(10) extproc('QsnCrtInpBuf');
  bufSize int(10) const;
  incr int(10) const;
  maxSize int(10) const;
  handle int(10) options(*omit);
  err likeds(ErrC_t) options(*omit);
end-pr;
dcl-pr QsnDltBuf int(10) extproc('QsnDltBuf');
  h int(10) const;
  err likeds(ErrC_t) options(*omit);
end-pr;
dcl-pr QsnClrBuf int(10) extproc('QsnClrBuf');
  h int(10) const;
  err likeds(ErrC_t) options(*omit);
end-pr;
dcl-pr QsnClrScr int(10) extproc('QsnClrScr');
  mode char(1) const;
  cmdbuf int(10) const;
  env int(10) const;
  err likeds(ErrC_t) options(*omit);
end-pr;
dcl-pr QsnWrtDta int(10) extproc('QsnWrtDta');
  dta char(32767) const options(*varsize);
  len int(10) const;
  fldid int(10) const;
  row int(10) const;
  col int(10) const;
  sMono char(1) const;
  eMono char(1) const;
  sColor char(1) const;
  eColor char(1) const;
  cmdbuf int(10) const;
  env int(10) const;
  err likeds(ErrC_t) options(*omit);
end-pr;
dcl-pr QsnSetFld int(10) extproc('QsnSetFld');
  fldid int(10) const;
  len int(10) const;
  row int(10) const;
  col int(10) const;
  ffw uns(5) const;
  fcw uns(5) const;
  nfcw int(10) const;
  mono char(1) const;
  color char(1) const;
  cmdbuf int(10) const;
  env int(10) const;
  err likeds(ErrC_t) options(*omit);
end-pr;
dcl-pr QsnSetCsrAdr int(10) extproc('QsnSetCsrAdr');
  fldid int(10) const;
  row int(10) const;
  col int(10) const;
  cmdbuf int(10) const;
  env int(10) const;
  err likeds(ErrC_t) options(*omit);
end-pr;
dcl-pr QsnReadMDT int(10) extproc('QsnReadMDT');
  cc1 char(1) const;
  cc2 char(1) const;
  nflds int(10) options(*omit);
  inbuf int(10) const;
  cmdbuf int(10) const;
  env int(10) const;
  err likeds(ErrC_t) options(*omit);
end-pr;
dcl-pr QsnRtvBufLen int(10) extproc('QsnRtvBufLen');
  h int(10) const;
  blen int(10) options(*omit);
  err likeds(ErrC_t) options(*omit);
end-pr;
dcl-pr QsnPutBuf int(10) extproc('QsnPutBuf');
  cmdbuf int(10) const;
  env int(10) const;
  err likeds(ErrC_t) options(*omit);
end-pr;
dcl-pr QsnRtvReadInf int(10) extproc('QsnRtvReadInf');
  inbuf int(10) const;
  inf likeds(RI_t);
  len int(10) const;
  env int(10) const;
  err likeds(ErrC_t) options(*omit);
end-pr;
dcl-pr QsnRtvFldInf int(10) extproc('QsnRtvFldInf');
  inbuf int(10) const;
  idx int(10) const;
  inf likeds(FI_t);
  len int(10) const;
  env int(10) const;
  err likeds(ErrC_t) options(*omit);
end-pr;
dcl-pr QsnQryModSup int(10) extproc('QsnQryModSup');
  mode char(1) const;
  sup char(1);
  env int(10) const;
  err likeds(ErrC_t) options(*omit);
end-pr;
dcl-pr QsnSavScr int(10) extproc('QsnSavScr');
  inbuf int(10) options(*omit);
  cmdbuf int(10) const;
  env int(10) const;
  err likeds(ErrC_t) options(*omit);
end-pr;
dcl-pr QUHDSPH extpgm('QUHDSPH');
  ids char(52) dim(40) const options(*varsize);
  nids int(10) const;
  htype int(10) dim(2) const;
  title char(55) const;
  schidx char(20) const;
  dtype char(1) const;
  ul int(10) dim(2) const;
  lr int(10) dim(2) const;
  csr int(10) dim(2) const;
  err likeds(ErrX_t);
end-pr;

//--- global state ----------------------------------------------------
dcl-ds ErrC likeds(ErrC_t) inz;
dcl-ds RI likeds(RI_t) inz;

// screen
dcl-s cmdBuf int(10) inz(0);
dcl-s inpBuf int(10) inz(0);
dcl-s bufMax int(10) inz(7000);
dcl-s bufCap int(10) inz(6144);   // size the buffer can really grow to
dcl-s savBuf int(10) inz(0);
dcl-s nFlush int(10) inz(0);
dcl-s nFld int(10);

//=====================================================================
// screen layer over the Dynamic Screen Manager
//=====================================================================
dcl-proc scrInit export;
  dcl-s sup char(1);
  ErrC.prov = 0;
  // the display file I/O buffer limits the DSM buffers (7345 bytes
  // on a typical device): try a large one first, then smaller ones
  bufMax = 16000;
  monitor;
    cmdBuf = QsnCrtCmdBuf(4096: 1024: bufMax: *omit: ErrC);
  on-error;
    bufMax = 7000;
    monitor;
      cmdBuf = QsnCrtCmdBuf(4096: 1024: bufMax: *omit: ErrC);
    on-error;
      bufMax = 3800;
      cmdBuf = QsnCrtCmdBuf(2048: 512: bufMax: *omit: ErrC);
    endmon;
  endmon;
  // a buffer grows from its initial size in whole increments, so it can
  // never get past the last step below the maximum (6144 for 7000)
  if bufMax < 4096;
    bufCap = 2048 + %div(bufMax - 2048: 512) * 512;
  else;
    bufCap = 4096 + %div(bufMax - 4096: 1024) * 1024;
  endif;
  if bufMax < 4096;
    inpBuf = QsnCrtInpBuf(2048: 512: bufMax: *omit: ErrC);
  else;
    inpBuf = QsnCrtInpBuf(4096: 1024: bufMax: *omit: ErrC);
  endif;
  sup = '0';
  monitor;
    QsnQryModSup('4': sup: 0: ErrC);
  on-error;
    sup = '0';
  endmon;
  ds4ok = (sup = '1');
  monitor;
    savBuf = QsnSavScr(*omit: 0: 0: ErrC);
  on-error;
    savBuf = 0;
  endmon;
end-proc;

dcl-proc scrEnd export;
  // a direct QsnSavScr returns a command buffer that holds the
  // restore command and the saved data: sending it restores the screen
  monitor;
    if savBuf > 0;
      QsnPutBuf(savBuf: 0: ErrC);
      QsnDltBuf(savBuf: ErrC);
      savBuf = 0;
    endif;
  on-error;
  endmon;
  monitor;
    QsnDltBuf(cmdBuf: ErrC);
    QsnDltBuf(inpBuf: ErrC);
  on-error;
  endmon;
end-proc;

dcl-proc setMode export;
  dcl-pi *n;
    m char(1) const;
  end-pi;
  if m = '4' and ds4ok;
    scrMode = '4';
  else;
    scrMode = '3';
  endif;
  geom();
end-proc;

dcl-proc geom export;
  if scrMode = '4';
    rows = 27;
    cols = 132;
  else;
    rows = 24;
    cols = 80;
  endif;
  W = cols - 9;
  if D.full;
    dTop = 3;
    dRows = rows - 3;
  else;
    dTop = 4;
    dRows = rows - 6;
  endif;
end-proc;

dcl-proc sBegin export;
  // DSM checks positions against the mode the display is in now, so
  // a change between 24x80 and 27x132 is done directly first
  if hwMode <> scrMode;
    QsnClrScr(scrMode: 0: 0: ErrC);
    hwMode = scrMode;
  endif;
  QsnClrBuf(cmdBuf: ErrC);
  QsnClrScr(scrMode: cmdBuf: 0: ErrC);
  nFld = 0;
end-proc;

// send what is in the command buffer when it is getting full, so a
// busy 27x132 screen never overflows the display I/O buffer
dcl-proc sRoom;
  dcl-pi *n;
    need int(10) const;
  end-pi;
  dcl-s bl int(10) inz(0);
  QsnRtvBufLen(cmdBuf: bl: ErrC);
  if bl + need + 128 > bufCap;
    nFlush += 1;
    QsnPutBuf(cmdBuf: 0: ErrC);
    QsnClrBuf(cmdBuf: ErrC);
  endif;
end-proc;

// text with a starting attribute in the position before it
dcl-proc sText export;
  dcl-pi *n;
    row int(10) const;
    col int(10) const;
    txt varchar(400) const;
    attr char(1) const;
  end-pi;
  dcl-s t char(400);
  dcl-s l int(10);
  dcl-s c int(10);
  c = col;
  if c < 2;
    c = 2;
  endif;
  if row < 1 or row > rows or c > cols;
    return;
  endif;
  l = %len(txt);
  if l > cols - c + 1;
    l = cols - c + 1;
  endif;
  if l <= 0;
    return;
  endif;
  t = txt;
  sRoom(l + 8);
  QsnWrtDta(t: l: 0: row: c: attr: ANONE: attr: ANONE: cmdBuf: 0: ErrC);
end-proc;

// one attribute byte at a position
dcl-proc sAttr;
  dcl-pi *n;
    row int(10) const;
    col int(10) const;
    attr char(1) const;
  end-pi;
  dcl-s a char(1);
  if row < 1 or row > rows or col < 1 or col > cols;
    return;
  endif;
  a = attr;
  QsnWrtDta(a: 1: 0: row: col: ANONE: ANONE: ANONE: ANONE: cmdBuf: 0: ErrC);
end-proc;

// an input field (attribute in col - 1) with its initial value
dcl-proc sField export;
  dcl-pi *n;
    row int(10) const;
    col int(10) const;
    len int(10) const;
    txt varchar(640) const;
    mono char(1) const;
    color char(1) const;
    ffw uns(5) const;
  end-pi;
  dcl-s t char(640);
  dcl-s l int(10);
  dcl-s fcw uns(5) inz(0);
  dcl-s endPos int(10);
  if len <= 0;
    return;
  endif;
  // background of a window: the text only, no input field
  if bgOnly;
    sText(row: col: padR(sub(txt: 1: %min(len: 400)): %min(len: 400)):
          color);
    return;
  endif;
  nFld += 1;
  sRoom(len + 24);
  QsnSetFld(nFld: len: row: col: ffw: fcw: 0: mono: color: cmdBuf: 0: ErrC);
  l = %len(%trimr(txt));
  if l > len;
    l = len;
  endif;
  if l > 0;
    t = txt;
    QsnWrtDta(t: l: 0: row: col: ANONE: ANONE: ANONE: ANONE: cmdBuf: 0: ErrC);
  endif;
  // close the attribute after the field
  endPos = (row - 1) * cols + (col - 1) + len;  // 0-based position after
  if endPos < rows * cols;
    sAttr(%div(endPos: cols) + 1: %rem(endPos: cols) + 1: AGRN);
  endif;
end-proc;

dcl-proc sCursor export;
  dcl-pi *n;
    row int(10) const;
    col int(10) const;
  end-pi;
  dcl-s r int(10);
  dcl-s c int(10);
  r = row;
  c = col;
  if r < 1 or r > rows;
    r = 2;
  endif;
  if c < 1 or c > cols;
    c = 2;
  endif;
  QsnSetCsrAdr(0: r: c: cmdBuf: 0: ErrC);
end-proc;

// send the screen, wait for an AID key, collect the changed fields
dcl-proc sGo export;
  dcl-s i int(10);
  dcl-s l int(10);
  dcl-s p pointer;
  dcl-s B char(640) based(p);
  dcl-s bl int(10);
  dcl-s bl2 int(10);
  bl = -1;
  bl2 = -1;
  // the output goes first, then a direct Read MDT fields waits for the
  // AID key (an input operation left in a reused command buffer is not
  // recognised by QsnPutGetBuf after the first screen: CPFA33E)
  monitor;
    QsnRtvBufLen(cmdBuf: bl: ErrC);
    QsnPutBuf(cmdBuf: 0: ErrC);
    QsnClrBuf(cmdBuf: ErrC);
    QsnReadMDT(x'00': x'00': *omit: inpBuf: 0: 0: ErrC);
    bl2 = 0;
  on-error;
    sndInfo('SEEU trace: len before read ' + n2s(bl) + ', after ' +
            n2s(bl2) + ', fields ' + n2s(nFld) + ', flushes ' +
            n2s(nFlush) + ', exc ' + PSDS.excId);
    sndEsc('SEEU screen I/O failed: ' + PSDS.excId);
  endmon;
  clear RI;
  QsnRtvReadInf(inpBuf: RI: %size(RI): 0: ErrC);
  aid = RI.aid;
  cRow = RI.row;
  cCol = RI.col;
  fN = RI.nflds;
  if fN > 90;
    fN = 90;
  endif;
  if fN < 0;
    fN = 0;
  endif;
  for i = 1 to fN;
    clear FI;
    QsnRtvFldInf(inpBuf: i: FI: %size(FI): 0: ErrC);
    fRow(i) = FI.row;
    fCol(i) = FI.col;
    l = FI.len;
    if l > 640;
      l = 640;
    endif;
    if l > 0 and FI.data <> *null;
      p = FI.data;
      fDta(i) = %xlate(x'00': ' ': %subst(B: 1: l));
    else;
      fDta(i) = '';
    endif;
  endfor;
end-proc;

// send the screen without waiting (status messages)
dcl-proc sShow;
  QsnPutBuf(cmdBuf: 0: ErrC);
end-proc;

// changed field that starts at row/col, 0 if none
dcl-proc fldAt;
  dcl-pi *n int(10);
    row int(10) const;
    col int(10) const;
  end-pi;
  dcl-s i int(10);
  for i = 1 to fN;
    if fRow(i) = row and fCol(i) >= col - 1 and fCol(i) <= col + 1;
      return i;
    endif;
  endfor;
  return 0;
end-proc;

// a one-line status message while something runs
dcl-proc busy export;
  dcl-pi *n;
    t varchar(200) const;
  end-pi;
  monitor;
    QsnClrBuf(cmdBuf: ErrC);
    sText(rows: 2: padR(t: cols - 2): AWHT);
    sShow();
  on-error;
  endmon;
end-proc;

//=====================================================================
// help (UIM panel group SEEU in the library of the program)
//=====================================================================
dcl-proc help export;
  dcl-pi *n;
    mods varchar(600) const;      // module names separated by blanks
    ctx varchar(32) const;        // contextual module
  end-pi;
  dcl-s ids char(52) dim(40);
  dcl-s n int(10);
  dcl-s k int(10);
  dcl-s p int(10);
  dcl-s q int(10);
  dcl-s w varchar(32);
  dcl-s ht int(10) dim(2);
  dcl-s ul int(10) dim(2);
  dcl-s lr int(10) dim(2);
  dcl-s cs int(10) dim(2);
  dcl-s m varchar(600);
  m = %trim(mods) + ' ';
  n = 0;
  k = 1;
  p = 1;
  dow p <= %len(m) and n < 40;
    q = %scan(' ': m: p);
    if q = 0;
      q = %len(m) + 1;
    endif;
    if q > p;
      w = %subst(m: p: q - p);
      n += 1;
      ids(n) = 'SEEU      ' + pgmLib + w;
      if w = ctx;
        k = n;
      endif;
    endif;
    p = q + 1;
  enddo;
  if n = 0;
    return;
  endif;
  ht(1) = k;
  ht(2) = k;
  ul(1) = 1;
  ul(2) = 1;
  lr(1) = rows;
  lr(2) = cols;
  cs(1) = cRow;
  cs(2) = cCol;
  ErrX.prov = 256;
  monitor;
    QUHDSPH(ids: n: ht: 'SEEU - Source Entry Editor Utility':
            '*NONE': 'N': ul: lr: cs: ErrX);
    hwMode = ' ';
    if ErrX.avail > 0;
      msg = 'Help is not available: ' + msgText(ErrX.msgid: '');
    endif;
  on-error;
    msg = 'Help is not available (panel group SEEU in ' + %trim(pgmLib) +
          ').';
  endmon;
end-proc;
