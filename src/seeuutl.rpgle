**FREE
//=====================================================================
// SEEU module SEEUUTL - strings, record buffer, clipboards
// (bound into program SEEU; shared declarations in seeu.rpgleinc)
//=====================================================================
ctl-opt nomain option(*srcstmt:*nodebugio) bnddir('QC2LE')
        stgmdl(*teraspace) alloc(*teraspace) ccsid(*char: *jobrun);
/copy seeu.rpgleinc

//--- declarations used only in this module --------------------------
dcl-c LNSZ 64;              // size of one record descriptor

//--- prototypes: other system APIs -----------------------------------
dcl-pr QCMDEXC extpgm('QCMDEXC');
  cmd char(32702) const options(*varsize);
  len packed(15:5) const;
end-pr;
dcl-pr QMHRTVM extpgm('QMHRTVM');
  rcv char(4096) options(*varsize);
  len int(10) const;
  fmt char(8) const;
  msgid char(7) const;
  msgf char(20) const;
  dta char(4096) const options(*varsize);
  dtalen int(10) const;
  repl char(10) const;
  fmtctl char(10) const;
  err likeds(ErrX_t);
end-pr;
dcl-s capCK int(10) inz(0);
dcl-s capCU int(10) inz(0);

//=====================================================================
// small helpers
//=====================================================================
// the variant characters as the job sees them, from Unicode
dcl-proc ccsInit export;
  // # $ @ _ ~ [ ] { } |
  RUNV = %char(u'002300240040005F007E005B005D007B007D007C');
  CMPV = '#$@_~[]{}|';
  NAMEX = %subst(RUNV: 1: 4);
  TILDE = %subst(RUNV: 5: 1);
end-proc;

// a literal of SEEU with variant characters, for display: the bytes of
// the compile CCSID become those of the job CCSID (only for SEEU's own
// literals, never for text from a source)
dcl-proc rtx export;
  dcl-pi *n varchar(4096);
    s varchar(4096) const;
  end-pi;
  if CMPV = RUNV or CMPV = '';
    return s;
  endif;
  return %xlate(CMPV: RUNV: s);
end-proc;

dcl-proc up export;
  dcl-pi *n varchar(4096);
    s varchar(4096) const;
  end-pi;
  return %xlate(LOWERS: UPPERS: s);
end-proc;

dcl-proc n2s export;
  dcl-pi *n varchar(20);
    n int(20) const;
  end-pi;
  return %char(n);
end-proc;

dcl-proc isNum export;
  dcl-pi *n ind;
    s varchar(64) const;
  end-pi;
  if %len(%trim(s)) = 0;
    return *off;
  endif;
  return %check(DIGITS: %trim(s)) = 0;
end-proc;

dcl-proc toInt export;
  dcl-pi *n int(10);
    s varchar(64) const;
    dft int(10) const;
  end-pi;
  if not isNum(s) or %len(%trim(s)) > 9;
    return dft;
  endif;
  return %int(%trim(s));
end-proc;

dcl-proc padR export;
  dcl-pi *n varchar(4096);
    s varchar(4096) const;
    n int(10) const;
  end-pi;
  dcl-s r varchar(4096);
  if n <= 0;
    return '';
  endif;
  r = s;
  if %len(r) >= n;
    return %subst(r: 1: n);
  endif;
  return r + blanks(n - %len(r));
end-proc;

dcl-proc blanks export;
  dcl-pi *n varchar(4096);
    n int(10) const;
  end-pi;
  dcl-s b char(4096) inz(*blanks);
  if n <= 0;
    return '';
  endif;
  return %subst(b: 1: %min(n: 4096));
end-proc;

dcl-proc rjust export;
  dcl-pi *n varchar(64);
    s varchar(64) const;
    n int(10) const;
  end-pi;
  if %len(s) >= n;
    return s;
  endif;
  return blanks(n - %len(s)) + s;
end-proc;

// substring that never fails: positions beyond the end give blanks
dcl-proc sub export;
  dcl-pi *n varchar(4096);
    s varchar(4096) const;
    from int(10) const;
    len int(10) const;
  end-pi;
  dcl-s r varchar(4096);
  dcl-s n int(10);
  if len <= 0 or from < 1;
    return '';
  endif;
  if from > %len(s);
    return blanks(len);
  endif;
  n = %len(s) - from + 1;
  if n >= len;
    return %subst(s: from: len);
  endif;
  r = %subst(s: from: n) + blanks(len - n);
  return r;
end-proc;

// overlay text into a string at a position, extending it with blanks
dcl-proc ovl export;
  dcl-pi *n varchar(4096);
    s varchar(4096) const;
    from int(10) const;
    t varchar(4096) const;
  end-pi;
  dcl-s r varchar(4096);
  dcl-s tail varchar(4096);
  if from < 1 or %len(t) = 0;
    return s;
  endif;
  r = sub(s: 1: from - 1);
  if from + %len(t) <= %len(s);
    tail = %subst(s: from + %len(t));
  else;
    tail = '';
  endif;
  return r + t + tail;
end-proc;

dcl-proc ymdToday export;
  dcl-pi *n int(10) end-pi;
  return %int(%char(%date(): *ymd0));
end-proc;

dcl-proc seqTxt export;
  dcl-pi *n char(7);
    i int(10) const;
  end-pi;
  dcl-s z char(6);
  if S.stmf;
    return %editc(%dec(i: 7: 0): 'X');
  endif;
  if i < 1 or i > nL;
    return ' ';
  endif;
  z = %editc(%dec(LN(i).seq: 6: 0): 'X');
  return %subst(z: 1: 4) + '.' + %subst(z: 5: 2);
end-proc;

dcl-proc datTxt export;
  dcl-pi *n char(7);
    i int(10) const;
  end-pi;
  if i < 1 or i > nL or LN(i).dat = 0;
    return ' ';
  endif;
  return ' ' + %editc(%dec(LN(i).dat: 6: 0): 'X');
end-proc;

dcl-proc seqEdit;
  dcl-pi *n varchar(8);
    v int(10) const;
  end-pi;
  dcl-s z char(6);
  z = %editc(%dec(v: 6: 0): 'X');
  return %subst(z: 1: 4) + '.' + %subst(z: 5: 2);
end-proc;

// "0012.50" / "12.5" / "12" -> 1250 ; -1 if not valid
dcl-proc seqParse export;
  dcl-pi *n int(10);
    s varchar(20) const;
  end-pi;
  dcl-s t varchar(20);
  dcl-s p int(10);
  dcl-s ip varchar(20);
  dcl-s fp varchar(20);
  t = %trim(s);
  if %len(t) = 0;
    return -1;
  endif;
  p = %scan('.': t);
  if p = 0;
    ip = t;
    fp = '';
  else;
    ip = %subst(t: 1: p - 1);
    if p < %len(t);
      fp = %subst(t: p + 1);
    else;
      fp = '';
    endif;
  endif;
  if %len(ip) = 0;
    ip = '0';
  endif;
  if not isNum(ip) or %len(ip) > 4;
    return -1;
  endif;
  if %len(fp) > 0 and (not isNum(fp) or %len(fp) > 2);
    return -1;
  endif;
  if %len(fp) = 1;
    fp = fp + '0';
  elseif %len(fp) = 0;
    fp = '00';
  endif;
  return %int(ip) * 100 + %int(fp);
end-proc;

// run a CL command; *on when it worked. The message id goes to lastMsgId.
dcl-proc cl export;
  dcl-pi *n ind;
    c varchar(3000) const;
  end-pi;
  lastMsgId = ' ';
  monitor;
    QCMDEXC(c: %len(c));
  on-error;
    lastMsgId = PSDS.excId;
    return *off;
  endmon;
  return *on;
end-proc;

// text of a message (QCPFMSG unless given) with its data
dcl-proc msgText export;
  dcl-pi *n varchar(240);
    id char(7) const;
    dta varchar(512) const;
    msgf char(20) const options(*nopass);
  end-pi;
  dcl-ds rt qualified;
    bret int(10);
    bavl int(10);
    lenRet int(10);
    lenAvl int(10);
    hRet int(10);
    hAvl int(10);
    txt char(512);
  end-ds;
  dcl-s mf char(20) inz('QCPFMSG   *LIBL');
  dcl-s d char(512);
  if %parms >= 3;
    mf = msgf;
  endif;
  if id = ' ';
    return '';
  endif;
  d = dta;
  ErrX.prov = 256;
  monitor;
    QMHRTVM(rt: %size(rt): 'RTVM0100': id: mf: d: %len(dta): '*YES':
            '*NO': ErrX);
  on-error;
    return id;
  endmon;
  if ErrX.avail > 0 or rt.lenRet <= 0;
    return id;
  endif;
  return id + ' ' + %trim(%subst(rt.txt: 1: %min(rt.lenRet: 230)));
end-proc;

//=====================================================================
// the record buffer
//=====================================================================
dcl-proc lnEnsure export;
  dcl-pi *n ind;
    need int(10) const;
  end-pi;
  dcl-s nc int(10);
  if need <= capL;
    return *on;
  endif;
  if need > MAXL;
    return *off;
  endif;
  nc = capL * 2;
  if nc < 1024;
    nc = 1024;
  endif;
  if nc < need;
    nc = need;
  endif;
  if nc > MAXL;
    nc = MAXL;
  endif;
  if pLN = *null;
    pLN = %alloc(nc * LNSZ);
  else;
    pLN = %realloc(pLN: nc * LNSZ);
  endif;
  capL = nc;
  return *on;
end-proc;

// insert k empty records before position p (1..nL+1)
dcl-proc lnIns export;
  dcl-pi *n ind;
    p int(10) const;
    k int(10) const;
  end-pi;
  dcl-s j int(10);
  if k <= 0;
    return *on;
  endif;
  if not lnEnsure(nL + k);
    msg = 'The member cannot hold more than ' + n2s(MAXL) + ' records.';
    return *off;
  endif;
  if p <= nL;
    memmove(%addr(LN(p + k)): %addr(LN(p)): (nL - p + 1) * LNSZ);
  endif;
  for j = p to p + k - 1;
    clear LN(j);
    LN(j).txt = *null;
    LN(j).msg = *null;
  endfor;
  nL += k;
  return *on;
end-proc;

dcl-proc lnFree1 export;
  dcl-pi *n;
    i int(10) const;
  end-pi;
  if LN(i).txt <> *null;
    dealloc(n) LN(i).txt;
  endif;
  if LN(i).msg <> *null;
    dealloc(n) LN(i).msg;
  endif;
end-proc;

// delete k records from position p
dcl-proc lnDel export;
  dcl-pi *n;
    p int(10) const;
    k int(10) const;
  end-pi;
  dcl-s j int(10);
  dcl-s kk int(10);
  kk = k;
  if p < 1 or p > nL or kk <= 0;
    return;
  endif;
  if p + kk - 1 > nL;
    kk = nL - p + 1;
  endif;
  for j = p to p + kk - 1;
    lnFree1(j);
  endfor;
  if p + kk <= nL;
    memmove(%addr(LN(p)): %addr(LN(p + kk)): (nL - p - kk + 1) * LNSZ);
  endif;
  nL -= kk;
end-proc;

dcl-proc lnFreeAll export;
  dcl-s j int(10);
  for j = 1 to nL;
    lnFree1(j);
  endfor;
  nL = 0;
  if pLN <> *null;
    dealloc(n) pLN;
  endif;
  capL = 0;
end-proc;

dcl-proc lnGet export;
  dcl-pi *n varchar(4096);
    i int(10) const;
  end-pi;
  if i < 1 or i > nL;
    return '';
  endif;
  if LN(i).len <= 0 or LN(i).txt = *null;
    return '';
  endif;
  pTB = LN(i).txt;
  return %subst(TB: 1: LN(i).len);
end-proc;

// set the text of record i; trailing blanks are dropped unless keep
dcl-proc lnSet export;
  dcl-pi *n;
    i int(10) const;
    t varchar(4096) const;
    keep ind const options(*nopass);
  end-pi;
  dcl-s l int(10);
  dcl-s c int(10);
  if %parms >= 3 and keep;
    l = %len(t);
  else;
    l = %len(%trimr(t));
  endif;
  if l > LN(i).cap or LN(i).txt = *null;
    c = l + 16;
    if c < 32;
      c = 32;
    endif;
    if LN(i).txt = *null;
      LN(i).txt = %alloc(c);
    else;
      LN(i).txt = %realloc(LN(i).txt: c);
    endif;
    LN(i).cap = c;
  endif;
  if l > 0;
    pTB = LN(i).txt;
    %subst(TB: 1: l) = %subst(t: 1: l);
  endif;
  LN(i).len = l;
end-proc;

dcl-proc lnMsg export;
  dcl-pi *n varchar(132);
    i int(10) const;
  end-pi;
  if i < 1 or i > nL or LN(i).msg = *null or LN(i).mlen <= 0;
    return '';
  endif;
  pMB = LN(i).msg;
  return %subst(MB: 1: LN(i).mlen);
end-proc;

dcl-proc lnSetMsg export;
  dcl-pi *n;
    i int(10) const;
    m varchar(240) const;
  end-pi;
  dcl-s l int(10);
  if i < 1 or i > nL;
    return;
  endif;
  l = %len(%trimr(m));
  if l > 132;
    l = 132;
  endif;
  if l = 0;
    if LN(i).msg <> *null;
      dealloc(n) LN(i).msg;
    endif;
    LN(i).mlen = 0;
    return;
  endif;
  if LN(i).msg = *null;
    LN(i).msg = %alloc(132);
  endif;
  pMB = LN(i).msg;
  MB = %subst(m: 1: l);
  LN(i).mlen = l;
end-proc;

// a record that is saved (not a temporary line)
dcl-proc isData;
  dcl-pi *n ind;
    i int(10) const;
  end-pi;
  if i < 1 or i > nL;
    return *off;
  endif;
  return LN(i).kind = ' ';
end-proc;

// record changed by the user: date, flag, syntax check
dcl-proc touch export;
  dcl-pi *n;
    i int(10) const;
  end-pi;
  LN(i).chg = '1';
  LN(i).dat = today;
  S.changed = *on;
  S.verified = *off;
end-proc;

//--- clipboards ------------------------------------------------------
dcl-proc clipClear export;
  dcl-pi *n;
    which char(1) const;
  end-pi;
  dcl-s j int(10);
  if which = 'K';
    for j = 1 to nCK;
      if CK(j).txt <> *null;
        dealloc(n) CK(j).txt;
      endif;
    endfor;
    nCK = 0;
  else;
    for j = 1 to nCU;
      if CU(j).txt <> *null;
        dealloc(n) CU(j).txt;
      endif;
    endfor;
    nCU = 0;
  endif;
end-proc;

dcl-proc clipAdd export;
  dcl-pi *n;
    which char(1) const;
    t varchar(4096) const;
    dat int(10) const;
  end-pi;
  dcl-s l int(10);
  dcl-s nc int(10);
  l = %len(t);
  if which = 'K';
    if nCK + 1 > capCK;
      nc = capCK * 2;
      if nc < 256;
        nc = 256;
      endif;
      if nc > MAXL;
        nc = MAXL;
      endif;
      if nCK + 1 > nc;
        return;
      endif;
      if pCK = *null;
        pCK = %alloc(nc * LNSZ);
      else;
        pCK = %realloc(pCK: nc * LNSZ);
      endif;
      capCK = nc;
    endif;
    nCK += 1;
    clear CK(nCK);
    CK(nCK).txt = *null;
    CK(nCK).msg = *null;
    CK(nCK).dat = dat;
    CK(nCK).len = l;
    if l > 0;
      CK(nCK).txt = %alloc(l);
      pTB = CK(nCK).txt;
      %subst(TB: 1: l) = t;
    endif;
  else;
    if nCU + 1 > capCU;
      nc = capCU * 2;
      if nc < 256;
        nc = 256;
      endif;
      if nc > MAXL;
        nc = MAXL;
      endif;
      if nCU + 1 > nc;
        return;
      endif;
      if pCU = *null;
        pCU = %alloc(nc * LNSZ);
      else;
        pCU = %realloc(pCU: nc * LNSZ);
      endif;
      capCU = nc;
    endif;
    nCU += 1;
    clear CU(nCU);
    CU(nCU).txt = *null;
    CU(nCU).msg = *null;
    CU(nCU).dat = dat;
    CU(nCU).len = l;
    if l > 0;
      CU(nCU).txt = %alloc(l);
      pTB = CU(nCU).txt;
      %subst(TB: 1: l) = t;
    endif;
  endif;
end-proc;

dcl-proc clipGet export;
  dcl-pi *n varchar(4096);
    which char(1) const;
    j int(10) const;
  end-pi;
  if which = 'K';
    if j < 1 or j > nCK or CK(j).len = 0;
      return '';
    endif;
    pTB = CK(j).txt;
    return %subst(TB: 1: CK(j).len);
  endif;
  if j < 1 or j > nCU or CU(j).len = 0;
    return '';
  endif;
  pTB = CU(j).txt;
  return %subst(TB: 1: CU(j).len);
end-proc;

// paste a clipboard as new records before position p, n times
dcl-proc clipPaste export;
  dcl-pi *n int(10);
    which char(1) const;
    p int(10) const;
    times int(10) const;
  end-pi;
  dcl-s cnt int(10);
  dcl-s t int(10);
  dcl-s j int(10);
  dcl-s q int(10);
  if which = 'K';
    cnt = nCK;
  else;
    cnt = nCU;
  endif;
  if cnt = 0 or times <= 0;
    return 0;
  endif;
  if not lnIns(p: cnt * times);
    return 0;
  endif;
  q = p;
  for t = 1 to times;
    for j = 1 to cnt;
      lnSet(q: clipGet(which: j): S.stmf);
      touch(q);
      q += 1;
    endfor;
  endfor;
  seqAssign(p: cnt * times);
  return cnt * times;
end-proc;

//=====================================================================
// sequence numbers
//=====================================================================
dcl-proc reseqAll export;
  dcl-pi *n;
    start int(10) const;
    inc int(10) const;
  end-pi;
  dcl-s j int(10);
  dcl-s v int(10);
  dcl-s st int(10);
  dcl-s ic int(10);
  dcl-s cnt int(10);
  st = start;
  ic = inc;
  cnt = 0;
  for j = 1 to nL;
    if LN(j).kind = ' ' or LN(j).kind = 'I' or LN(j).kind = 'J';
      cnt += 1;
    endif;
  endfor;
  if st < 1;
    st = 100;
  endif;
  if ic < 1;
    ic = 100;
  endif;
  // keep inside 9999.99
  if st + (cnt - 1) * ic > 999999;
    st = 1;
    ic = %div(999998: %max(cnt: 1));
    if ic >= 100;
      ic = 100;
      st = 100;
    elseif ic >= 10;
      ic = 10;
      st = 10;
    else;
      ic = 1;
    endif;
  endif;
  v = st;
  for j = 1 to nL;
    LN(j).seq = v;
    if LN(j).kind = ' ' or LN(j).kind = 'I' or LN(j).kind = 'J';
      v += ic;
    endif;
  endfor;
end-proc;

// give sequence numbers to k new records at p..p+k-1
dcl-proc seqAssign export;
  dcl-pi *n;
    p int(10) const;
    k int(10) const;
  end-pi;
  dcl-s a int(10);
  dcl-s b int(10);
  dcl-s inc int(10);
  dcl-s j int(10);
  if S.stmf or k <= 0;
    return;
  endif;
  a = 0;
  for j = p - 1 downto 1;
    if LN(j).kind <> 'F';
      a = LN(j).seq;
      leave;
    endif;
  endfor;
  b = 1000000;
  for j = p + k to nL;
    if LN(j).kind <> 'F';
      b = LN(j).seq;
      leave;
    endif;
  endfor;
  if a + k * 100 < b and a + k * 100 <= 999999;
    inc = 100;
  elseif a + k * 10 < b and a + k * 10 <= 999999;
    inc = 10;
  elseif a + k < b and a + k <= 999999;
    inc = 1;
  else;
    reseqAll(100: 100);
    msg = 'Records were resequenced to make room for the new records.';
    return;
  endif;
  for j = p to p + k - 1;
    a += inc;
    LN(j).seq = a;
  endfor;
end-proc;

// index of the record with the sequence number, or the next smaller one
dcl-proc findSeq export;
  dcl-pi *n int(10);
    v int(10) const;
  end-pi;
  dcl-s j int(10);
  dcl-s best int(10);
  if S.stmf;
    if %div(v: 100) < 1;
      return 1;
    endif;
    if %div(v: 100) > nL;
      return nL;
    endif;
    return %div(v: 100);
  endif;
  best = 1;
  for j = 1 to nL;
    if LN(j).kind = 'F';
      iter;
    endif;
    if LN(j).seq = v;
      return j;
    endif;
    if LN(j).seq < v;
      best = j;
    else;
      leave;
    endif;
  endfor;
  return best;
end-proc;

// "1 record", "5 records"
dcl-proc nRecs export;
  dcl-pi *n varchar(20);
    n int(10) const;
  end-pi;
  if n = 1;
    return '1 record';
  endif;
  return n2s(n) + ' records';
end-proc;

// characters of data a record can hold (80 for a stream file)
dcl-proc recWidth export;
  dcl-pi *n int(10);
  end-pi;
  if S.stmf or S.maxLen <= 0;
    return 80;
  endif;
  return S.maxLen;
end-proc;
