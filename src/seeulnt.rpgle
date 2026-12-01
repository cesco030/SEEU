**FREE
//=====================================================================
// SEEU module SEEULNT - LINT
// (bound into program SEEU; shared declarations in seeu.rpgleinc)
//=====================================================================
ctl-opt nomain option(*srcstmt:*nodebugio) bnddir('QC2LE')
        stgmdl(*teraspace) alloc(*teraspace) ccsid(*char: *jobrun);
/copy seeu.rpgleinc

//--- declarations used only in this module --------------------------
dcl-s syHead int(10) dim(4093);
dcl-s HCH varchar(40);           // A-Z 0-9 and NAMEX (hashNm)
dcl-ds LF likeds(LF_t) dim(1000);
dcl-s nLF int(10);
dcl-s lfPos int(10);
dcl-s lfWarnOnly ind;
dcl-s litTxt varchar(100) dim(500);
dcl-s litCnt int(10) dim(500);
dcl-s litIdx int(10) dim(500);
dcl-s nLit int(10);
dcl-s sqlU int(10) dim(500);
dcl-s sqlV varchar(10) dim(500);
dcl-s nSqlU int(10);
dcl-s sqlWhenever ind;

//=====================================================================
// LINT: quality checks beyond the compiler (RPG IV). Rules in the
// spirit of the vscode-rpgle linter, done natively on the block
// structure (blkScan) and the symbol table (symBuild).
//=====================================================================

// hash of a name (upper case) for the symbol chains
dcl-proc hashNm;
  dcl-pi *n int(10);
    nm varchar(64) const;
  end-pi;
  dcl-s h int(10);
  dcl-s j int(10);
  if HCH = '';
    HCH = UPPERS + DIGITS + NAMEX;
  endif;
  h = 0;
  for j = 1 to %len(nm);
    h = %rem(h * 37 + %scan(%subst(nm: j: 1): HCH): 4093);
  endfor;
  return h + 1;
end-proc;

dcl-proc symHash;
  dcl-s k int(10);
  dcl-s h int(10);
  syHead(*) = 0;
  for k = 1 to nSY;
    h = hashNm(SY(k).nu);
    SY(k).nxt = syHead(h);
    syHead(h) = k;
    SY(k).uses = 0;
  endfor;
end-proc;

dcl-proc lintOn;
  dcl-pi *n ind;
    code varchar(10) const;
  end-pi;
  return %scan(' ' + code + ' ': ' ' + D.lintOff + ' ') = 0;
end-proc;

dcl-proc lfAdd;
  dcl-pi *n;
    i int(10) const;
    sev char(1) const;
    code varchar(10) const;
    txt varchar(200) const;
  end-pi;
  if nLF >= %elem(LF) or not lintOn(code);
    return;
  endif;
  if lfWarnOnly and sev <> 'W';
    return;
  endif;
  nLF += 1;
  LF(nLF).idx = i;
  LF(nLF).sev = sev;
  LF(nLF).code = code;
  LF(nLF).txt = txt;
end-proc;

// a name is used in record i (pr = its procedure, q = qualifier)
dcl-proc lintUse;
  dcl-pi *n;
    u varchar(64) const;
    q varchar(64) const;
    i int(10) const;
    pr int(10) const;
  end-pi;
  dcl-s k int(10);
  dcl-s best int(10);
  dcl-s bs int(10);
  dcl-s sc int(10);
  // a name on its own definition record is not a use
  k = syHead(hashNm(u));
  dow k > 0;
    if SY(k).nu = u and SY(k).cpy = 0 and SY(k).idx = i;
      return;
    endif;
    k = SY(k).nxt;
  enddo;
  best = 0;
  bs = 0;
  k = syHead(hashNm(u));
  dow k > 0;
    if SY(k).nu = u;
      sc = 0;
      if SY(k).scope = -1;
        sc = 0;
      elseif q <> '' and up(parLast(SY(k).par)) = q;
        sc = 9;
      elseif SY(k).scope > 0 and SY(k).scope = pr and SY(k).cpy = 0;
        sc = 8;
      elseif SY(k).scope = 0 and SY(k).cpy = 0;
        sc = 6;
      elseif SY(k).scope = 0;
        sc = 4;
      endif;
      if sc > bs;
        best = k;
        bs = sc;
      endif;
    endif;
    k = SY(k).nxt;
  enddo;
  if best > 0;
    SY(best).uses += 1;
  endif;
end-proc;

// the code of record i: literals and comments blanked (cu, in upper
// case) and the original text (co); first = first position of code
dcl-proc lintCode;
  dcl-pi *n ind;
    i int(10) const;
    k char(1) const;
    code varchar(4096) const;
    cu varchar(4096);
    co varchar(4096);
    keepLits ind const;
  end-pi;
  dcl-s t varchar(4096);
  dcl-s j int(10);
  dcl-s ch char(1);
  dcl-s inq ind;
  dcl-s ls int(10);
  dcl-s c6 char(1);
  t = lnGet(i);
  if k = 'F';
    co = code;
  else;
    co = sub(t: 1: 80);
    c6 = up(sub(t: 6: 1));
    // sequence area and spec letter; C spec control level and
    // conditioning indicators; D and P spec names (definitions)
    if %len(co) >= 6;
      %subst(co: 1: 6) = '      ';
    endif;
    if c6 = 'C' and %len(co) >= 11;
      %subst(co: 7: 5) = '     ';
    endif;
    if (c6 = 'D' or c6 = 'P') and %len(co) >= 7;
      %subst(co: 7: %min(15: %len(co) - 6)) = ' ';
    endif;
  endif;
  cu = up(co);
  inq = *off;
  ls = 0;
  for j = 1 to %len(cu);
    ch = %subst(cu: j: 1);
    if ch = QUOTE;
      if inq;
        // end of a literal (two quotes = one quote inside it)
        if j < %len(cu) and %subst(cu: j + 1: 1) = QUOTE;
          %subst(cu: j: 1) = ' ';
          j += 1;
          %subst(cu: j: 1) = ' ';
          iter;
        endif;
        if keepLits and j - ls - 1 >= 3;
          litAdd(%subst(co: ls + 1: %min(j - ls - 1: 200)): i);
        endif;
        inq = *off;
      else;
        inq = *on;
        ls = j;
      endif;
      %subst(cu: j: 1) = ' ';
      iter;
    endif;
    if inq;
      %subst(cu: j: 1) = ' ';
      iter;
    endif;
    if ch = '/' and j < %len(cu) and %subst(cu: j + 1: 1) = '/' and
       k = 'F';
      cu = %subst(cu: 1: j - 1);
      leave;
    endif;
  endfor;
  return *on;
end-proc;

dcl-proc litAdd;
  dcl-pi *n;
    l varchar(200) const;
    i int(10) const;
  end-pi;
  dcl-s k int(10);
  dcl-s v varchar(100);
  v = %subst(l: 1: %min(%len(l): 100));
  if %trim(v) = '';
    return;
  endif;
  for k = 1 to nLit;
    if litTxt(k) = v;
      litCnt(k) += 1;
      return;
    endif;
  endfor;
  if nLit < %elem(litTxt);
    nLit += 1;
    litTxt(nLit) = v;
    litCnt(nLit) = 1;
    litIdx(nLit) = i;
  endif;
end-proc;

// fixed-form operation codes and what free form uses instead
dcl-proc oldOp;
  dcl-pi *n varchar(100);
    op varchar(10) const;
    sev char(1);
  end-pi;
  dcl-s o varchar(10);
  dcl-s p int(10);
  o = op;
  p = %scan('(': o);
  if p > 1;
    o = %subst(o: 1: p - 1);
  endif;
  sev = 'I';
  select;
  when o = 'GOTO' or o = 'TAG' or (%len(o) = 5 and %subst(o: 1: 3) = 'CAB');
    sev = 'W';
    return o + ' jumps: a loop with LEAVE / ITER is clearer';
  when o = 'MOVE' or o = 'MOVEL';
    return o + ': EVAL with %SUBST, %CHAR, %DEC... says what it does';
  when o = 'MOVEA';
    return 'MOVEA: %SUBARR or a loop';
  when o = 'Z-ADD' or o = 'Z-SUB' or o = 'ADD' or o = 'SUB' or
       o = 'MULT' or o = 'DIV' or o = 'MVR' or o = 'SQRT' or o = 'XFOOT';
    return o + ': an expression (EVAL, %REM, %SQRT, %XFOOT)';
  when o = 'COMP';
    return 'COMP: IF with a comparison';
  when o = 'SETON' or o = 'SETOFF';
    return o + ': *INxx = *ON / *OFF, or a named indicator';
  when o = 'CALL' or o = 'PARM' or o = 'PLIST';
    return o + ': a prototype (DCL-PR EXTPGM) and CALLP';
  when o = 'KLIST' or o = 'KFLD';
    return o + ': %KDS or the keys in parentheses';
  when o = 'DEFINE';
    return 'DEFINE: DCL-S ... LIKE';
  when %len(o) = 5 and %subst(o: 1: 3) = 'CAS';
    return o + ': SELECT / WHEN with EXSR';
  when o = 'LOOKUP';
    return 'LOOKUP: %LOOKUP or %TLOOKUP';
  when o = 'SCAN';
    return 'SCAN: %SCAN';
  when o = 'CHECK' or o = 'CHECKR';
    return o + ': %' + o;
  when o = 'XLATE';
    return 'XLATE: %XLATE';
  when o = 'SUBST';
    return 'SUBST: %SUBST';
  when o = 'CAT';
    return 'CAT: the + operator';
  when o = 'EXTRCT';
    return 'EXTRCT: %SUBDT';
  when o = 'ADDDUR' or o = 'SUBDUR';
    return o + ': date arithmetic with %DAYS, %MONTHS... and %DIFF';
  when o = 'TIME';
    return 'TIME: %DATE, %TIME, %TIMESTAMP';
  when %len(o) = 4 and (%subst(o: 1: 2) = 'IF' or %subst(o: 1: 2) = 'OR' or
       %subst(o: 1: 2) = 'WH');
    return o + ': IF / WHEN with an expression';
  when %len(o) = 5 and (%subst(o: 1: 3) = 'DOW' or %subst(o: 1: 3) = 'DOU' or
       %subst(o: 1: 3) = 'AND');
    return o + ': DOW / DOU / IF with an expression';
  endsl;
  return '';
end-proc;

// is the SQL statement checked by one of the next two statements?
// (j = first record after the statement)
dcl-proc sqlChecked;
  dcl-pi *n ind;
    j0 int(10) const;
    ff ind const;
  end-pi;
  dcl-s j int(10);
  dcl-s n int(10);
  dcl-s k char(1);
  dcl-s code varchar(4096);
  dcl-s s varchar(4096);
  j = j0;
  n = 0;
  dow j <= nL and n < 2;
    if LN(j).kind <> ' ';
      j += 1;
      iter;
    endif;
    k = r4Kind(j: ff: code);
    if k = 'C' or k = 'B' or k = 'D';
      j += 1;
      iter;
    endif;
    if k = 'F';
      if BS(j).knd = 'K';
        j += 1;
        iter;
      endif;
      s = up(stmtFrom(j: ff));
    else;
      s = up(sub(lnGet(j): 7: 74));
    endif;
    if %subst(s + '      ': 1: 5) = 'EXEC ' or
       %subst(s + '         ': 1: 9) = '/EXEC SQL';
      return *off;
    endif;
    if %scan('SQL': s) > 0;
      return *on;
    endif;
    n += 1;
    j += 1;
  enddo;
  return *off;
end-proc;

// one SQL statement (text after EXEC SQL) found at record i
dcl-proc lintSql;
  dcl-pi *n;
    s varchar(4096) const;
    i int(10) const;
    nextRec int(10) const;
    ff ind const;
  end-pi;
  dcl-s u varchar(4096);
  dcl-s v varchar(20);
  u = %trim(up(s));
  dow %scan('  ': u) > 0;
    u = %replace(' ': u: %scan('  ': u): 2);
  enddo;
  v = firstWord(u);
  if v = 'WHENEVER';
    sqlWhenever = *on;
    return;
  endif;
  if %scan('SELECT *': u) > 0;
    lfAdd(i: 'I': 'SELALL': 'SELECT * reads every column: list the ones ' +
          'the program uses');
  endif;
  if v = 'SELECT' or v = 'FETCH' or v = 'INSERT' or v = 'UPDATE' or
     v = 'DELETE' or v = 'OPEN' or v = 'CALL' or v = 'MERGE' or
     v = 'VALUES' or v = 'PREPARE' or v = 'EXECUTE';
    if not sqlChecked(nextRec: ff) and nSqlU < %elem(sqlU);
      nSqlU += 1;
      sqlU(nSqlU) = i;
      sqlV(nSqlU) = v;
    endif;
  endif;
end-proc;

// LINT [W | N]
dcl-proc lint export;
  dcl-pi *n;
    opt varchar(20) const;
  end-pi;
  dcl-s ff ind;
  dcl-s ctd int(10);
  dcl-s i int(10);
  dcl-s j int(10);
  dcl-s k int(10);
  dcl-s m int(10);
  dcl-s p int(10);
  dcl-s e int(10);
  dcl-s kd char(1);
  dcl-s code varchar(4096);
  dcl-s cu varchar(4096);
  dcl-s co varchar(4096);
  dcl-s t varchar(4096);
  dcl-s st varchar(4096);
  dcl-s w varchar(64);
  dcl-s u varchar(64);
  dcl-s q varchar(64);
  dcl-s prv varchar(64);
  dcl-s pr int(10);
  dcl-s c6 char(1);
  dcl-s sev char(1);
  dcl-s tx varchar(200);
  dcl-s hasCalc ind;
  dcl-s hasProc ind;
  dcl-s isDef ind;
  dcl-s skipNm varchar(64);
  dcl-s dep int(10);
  dcl-s y int(10);
  dcl-s isS ind;
  dcl-s cl char(10);
  dcl-s cf char(10);
  dcl-s cm char(10);
  dcl-s cpath varchar(512);
  dcl-s typ char(10);
  dcl-s txt char(50);
  dcl-s ok ind;
  dcl-s nW int(10);
  dcl-s pick int(10);
  dcl-ds tmp likeds(LF_t);
  dcl-s nmTxt varchar(80);
  dcl-s lastC int(10);
  if S.lang <> 'R4';
    msg = 'LINT checks RPG IV source.';
    return;
  endif;
  // LINT N: the next finding of the last LINT after the cursor record
  if opt = 'N' or opt = 'NEXT';
    if nLF = 0;
      msg = 'Run LINT first.';
      return;
    endif;
    if lfPos >= nLF;
      msg = 'No more lint findings: LINT shows the list again.';
      lfPos = 0;
      return;
    endif;
    lfPos += 1;
    k = lfPos;
    if S.stmf;
      i = %min(LF(k).key: nL);
    else;
      i = findSeq(LF(k).key);
    endif;
    gotoRec(i);
    msg = 'Lint ' + n2s(k) + '/' + n2s(nLF) + ': ' + LF(k).txt + rtx(' [') +
          LF(k).code + rtx(']');
    return;
  endif;
  lfWarnOnly = (opt = 'W' or opt = '*W' or opt = 'WARN');
  busy('Checking the source...');
  symBuild();
  symHash();
  ff = isFF();
  ctd = ctdStart(ff);
  nLF = 0;
  nLit = 0;
  nSqlU = 0;
  sqlWhenever = *off;
  hasCalc = *off;
  hasProc = *off;
  for k = 1 to nSY;
    if SY(k).knd = 'PC' and SY(k).cpy = 0;
      hasProc = *on;
    endif;
  endfor;

  //--- one pass over the records: uses, literals, SQL, opcodes ---
  for i = 1 to nL;
    if LN(i).kind <> ' ' or i >= ctd;
      iter;
    endif;
    kd = r4Kind(i: ff: code);
    if kd = 'C' or kd = 'B';
      iter;
    endif;
    // /COPY members that cannot be found
    if kd = 'D';
      if copyOf(i: isS: cl: cf: cm: cpath);
        if isS;
          ok = ifsAccess(cpath: 0) = 0;
          nmTxt = cpath;
        else;
          ok = mbrInfo(cl: cf: cm: typ: txt);
          nmTxt = %trim(cl) + '/' + %trim(cf) + '(' + %trim(cm) + ')';
        endif;
        if not ok and not isS and cl = '*LIBL';
          lfAdd(i: 'W': 'COPY': copyMiss(cf: cm));
        elseif not ok;
          lfAdd(i: 'W': 'COPY': 'The copy member ' + nmTxt + ' is not ' +
                'found');
        endif;
      elseif %len(%trim(code)) >= 9 and
             up(%subst(%trim(code): 1: 9)) = '/EXEC SQL';
        // (not a directive: handled with the fixed C specs below)
      endif;
      iter;
    endif;
    t = lnGet(i);
    c6 = up(sub(t: 6: 1));
    pr = procOf(i);
    skipNm = '';
    // statement starts in free form
    if kd = 'F' and BS(i).knd = 'S';
      st = stmtFrom(i: ff);
      w = firstWord(st);
      if %subst(w + '    ': 1: 4) <> 'DCL-' and
         %subst(w + '    ': 1: 4) <> 'END-' and w <> 'CTL-OPT' and
         not inDecl(i);
        hasCalc = *on;
      endif;
      // END-PROC x, END-DS x, DCL-PI x inside its procedure: the name is
      // not a use
      if %subst(w + '    ': 1: 4) = 'END-' or (w = 'DCL-PI' and pr > 0);
        skipNm = up(word2(st));
      endif;
      if w = 'EXEC';
        // the next record after the statement
        j = i + 1;
        dow j <= nL and (LN(j).kind <> ' ' or BS(j).knd = 'K');
          j += 1;
        enddo;
        p = %scan('SQL': up(st));
        if p > 0;
          lintSql(%subst(st: p + 3): i: j: ff);
        endif;
      endif;
    endif;
    // fixed-form calculations
    if kd = 'X' and c6 = 'C';
      hasCalc = *on;
      if up(sub(t: 7: 9)) = '/EXEC SQL';
        st = sub(t: 16: 65);
        j = i + 1;
        dow j <= nL;
          if LN(j).kind = ' ' and up(sub(lnGet(j): 6: 2)) = 'C+';
            st += ' ' + sub(lnGet(j): 8: 73);
          elseif LN(j).kind = ' ' and
                 up(sub(lnGet(j): 6: 10)) = 'C/END-EXEC';
            j += 1;
            leave;
          endif;
          j += 1;
        enddo;
        lintSql(st: i: j: ff);
        iter;
      endif;
      if sub(t: 7: 1) <> '+' and sub(t: 7: 1) <> '/';
        tx = oldOp(up(%trim(sub(t: 26: 10))): sev);
        if tx <> '';
          lfAdd(i: sev: 'OLDOP': tx);
        endif;
        // conditioning and resulting indicators 01-99
        if %check(DIGITS: sub(t: 10: 2)) = 0 or
           %check(DIGITS: sub(t: 71: 2)) = 0 or
           %check(DIGITS: sub(t: 73: 2)) = 0 or
           %check(DIGITS: sub(t: 75: 2)) = 0;
          lfAdd(i: 'I': 'NUMIND': 'Numbered indicator: a named ' +
                'indicator (DCL-S name IND) says what it means');
          lastC = i;
        endif;
      endif;
    endif;
    // the names in the code
    isDef = *off;
    if (kd = 'F' and BS(i).knd = 'S' and firstWord(stmtFrom(i: ff)) =
        'DCL-C') or (kd = 'X' and c6 = 'D' and up(sub(t: 24: 2)) = 'C ');
      isDef = *on;
    endif;
    lintCode(i: kd: code: cu: co: not isDef);
    if lastC <> i and (%scan('*IN0': cu) > 0 or %scan('*IN1': cu) > 0 or
       %scan('*IN2': cu) > 0 or %scan('*IN3': cu) > 0 or
       %scan('*IN4': cu) > 0 or %scan('*IN5': cu) > 0 or
       %scan('*IN6': cu) > 0 or %scan('*IN7': cu) > 0 or
       %scan('*IN8': cu) > 0 or %scan('*IN9': cu) > 0 or
       %scan('*IN(': cu) > 0);
      lfAdd(i: 'I': 'NUMIND': 'Numbered indicator: a named indicator ' +
            '(DCL-S name IND) says what it means');
    endif;
    prv = '';
    j = 1;
    dow j <= %len(cu);
      if not isNameCh(%subst(cu: j: 1));
        j += 1;
        iter;
      endif;
      e = j;
      dow e <= %len(cu) and isNameCh(%subst(cu: e: 1));
        e += 1;
      enddo;
      u = %subst(cu: j: %min(e - j: 64));
      q = '';
      if j > 1 and %subst(cu: j - 1: 1) = '.';
        q = prv;
      endif;
      // %BIF, *SPECIAL values (not a * between two operands), numbers
      if %scan(%subst(u: 1: 1): DIGITS) > 0 or
         (j > 1 and %subst(cu: j - 1: 1) = '%') or
         (j > 1 and %subst(cu: j - 1: 1) = '*' and
          (j = 2 or (not isNameCh(%subst(cu: j - 2: 1)) and
                     %subst(cu: j - 2: 1) <> ')')));
      elseif skipNm <> '' and u = skipNm;
        skipNm = '';
      else;
        lintUse(u: q: i: pr);
      endif;
      prv = u;
      j = e;
    enddo;
  endfor;

  //--- unused definitions ---
  if hasCalc;
    for k = 1 to nSY;
      if SY(k).cpy <> 0 or %subst(SY(k).nm: 1: 1) = '*';
        iter;
      endif;
      if SY(k).knd = 'S ' or SY(k).knd = 'C ' or SY(k).knd = 'DS' or
         SY(k).knd = 'PR' or SY(k).knd = 'PC' or SY(k).knd = 'SR' or
         SY(k).knd = 'CU' or (SY(k).knd = 'PM' and SY(k).scope >= 0);
        m = SY(k).uses;
        // a procedure and its prototype count together; a data
        // structure is used when one of its subfields is
        for j = 1 to nSY;
          if j <> k and SY(j).nu = SY(k).nu and
             (SY(k).knd = 'PR' or SY(k).knd = 'PC') and
             (SY(j).knd = 'PR' or SY(j).knd = 'PC');
            m += SY(j).uses;
          endif;
          if SY(k).knd = 'DS' and SY(j).knd = 'SF' and
             up(SY(j).par) = SY(k).nu and SY(j).cpy = 0;
            m += SY(j).uses;
          endif;
        endfor;
        if m > 0;
          iter;
        endif;
        if SY(k).knd = 'PC' and %scan('EXPORT': up(SY(k).def)) > 0;
          iter;
        endif;
        sev = 'W';
        if SY(k).knd = 'PM';
          sev = 'I';
        endif;
        lfAdd(SY(k).idx: sev: 'UNUSED': kindName(SY(k).knd) + ' ' +
              SY(k).nm + ' is never used');
      endif;
    endfor;
  endif;

  //--- local names that hide global ones; style of names ---
  for k = 1 to nSY;
    if SY(k).cpy <> 0;
      iter;
    endif;
    if SY(k).scope > 0 and (SY(k).knd = 'S ' or SY(k).knd = 'C ' or
       SY(k).knd = 'DS' or SY(k).knd = 'PM');
      j = syHead(hashNm(SY(k).nu));
      dow j > 0;
        if SY(j).nu = SY(k).nu and SY(j).scope = 0 and
           (SY(j).knd = 'S ' or SY(j).knd = 'C ' or SY(j).knd = 'DS');
          if SY(j).cpy = 0;
            tx = 'record ' + %trim(seqTxt(SY(j).idx));
          else;
            tx = CP(SY(j).cpy).label;
          endif;
          lfAdd(SY(k).idx: 'W': 'SHADOW': 'The local ' + SY(k).nm +
                ' hides the global ' + SY(j).nm + ' (' + tx + ')');
          leave;
        endif;
        j = SY(j).nxt;
      enddo;
    endif;
    if SY(k).knd = 'SR' and SY(k).scope = 0 and hasProc and
       %subst(SY(k).nm: 1: 1) <> '*';
      lfAdd(SY(k).idx: 'I': 'GLOBSR': 'Subroutine ' + SY(k).nm +
            ' outside the procedures: a procedure with parameters is ' +
            'clearer');
    endif;
    if SY(k).knd = 'C ' and SY(k).nm <> up(SY(k).nm);
      lfAdd(SY(k).idx: 'I': 'CONSTCASE': 'Constant ' + SY(k).nm +
            ' is not in capitals');
    endif;
  endfor;

  //--- nesting ---
  for i = 1 to nL;
    if LN(i).kind <> ' ' or i >= ctd or BS(i).role <> 'O';
      iter;
    endif;
    if not (BS(i).typ = 'IF' or BS(i).typ = 'DO' or BS(i).typ = 'FOR' or
       BS(i).typ = 'SL' or BS(i).typ = 'MON' or BS(i).typ = 'CS');
      iter;
    endif;
    dep = 0;
    y = i;
    m = 0;
    dow y > 0 and m < 300;
      if BS(y).role = 'O' and (BS(y).typ = 'IF' or BS(y).typ = 'DO' or
         BS(y).typ = 'FOR' or BS(y).typ = 'SL' or BS(y).typ = 'MON' or
         BS(y).typ = 'CS');
        dep += 1;
      endif;
      y = BS(y).encl;
      m += 1;
    enddo;
    if dep = 6;
      lfAdd(i: 'I': 'NEST': 'Nesting level 6: a procedure, LEAVE / ITER ' +
            'or an early RETURN would make it flatter');
    endif;
  endfor;

  //--- SQL without a check; literals used again and again ---
  if not sqlWhenever;
    for k = 1 to nSqlU;
      lfAdd(sqlU(k): 'W': 'SQLCHK': 'SQL ' + sqlV(k) + ' without a check ' +
            'of SQLCODE / SQLSTATE in the next statements');
    endfor;
  endif;
  for k = 1 to nLit;
    if litCnt(k) >= 3;
      tx = litTxt(k);
      if %len(tx) > 30;
        tx = %subst(tx: 1: 27) + '...';
      endif;
      lfAdd(litIdx(k): 'I': 'LITDUP': QUOTE + tx + QUOTE +
            ' is written ' + n2s(litCnt(k)) + ' times: a named constant ' +
            'is clearer');
    endif;
  endfor;

  //--- in record order ---
  for k = 2 to nLF;
    tmp = LF(k);
    j = k - 1;
    dow j >= 1 and LF(j).idx > tmp.idx;
      LF(j + 1) = LF(j);
      j -= 1;
    enddo;
    LF(j + 1) = tmp;
  endfor;
  nW = 0;
  for k = 1 to nLF;
    if S.stmf;
      LF(k).key = LF(k).idx;
    else;
      LF(k).key = LN(LF(k).idx).seq;
    endif;
    if LF(k).sev = 'W';
      nW += 1;
    endif;
  endfor;
  if nLF = 0;
    msg = 'LINT found nothing to remark.';
    if D.lintOff <> '';
      msg = 'LINT found nothing to remark (rules off: ' + D.lintOff + ').';
    endif;
    return;
  endif;
  // the window
  plClear();
  lfPos = 0;
  for k = 1 to nLF;
    tx = seqTxt(LF(k).idx) + ' ' + LF(k).sev + ' ' + padR(LF(k).code: 9) +
         ' ' + LF(k).txt;
    if LF(k).sev = 'W';
      plAdd(tx: LF(k).idx: '': AWHT);
    else;
      plAdd(tx: LF(k).idx);
    endif;
  endfor;
  pick = popList(' Lint: ' + n2s(nW) + ' warning(s), ' + n2s(nLF - nW) +
                 ' remark(s) ': 'Enter=Go to  F1=Help  F12=Close': *on:
                 'SEEU/LINT');
  if pick > 0;
    lfPos = pick;
    pushJump();
    gotoRec(LF(pick).idx);
    msg = 'Lint ' + n2s(pick) + '/' + n2s(nLF) + ': ' + LF(pick).txt +
          rtx(' [') + LF(pick).code + rtx(']. LINT N = next.');
  else;
    msg = 'Lint: ' + n2s(nW) + ' warning(s), ' + n2s(nLF - nW) +
          ' remark(s). LINT shows them, LINT N goes to the next one.';
  endif;
end-proc;
