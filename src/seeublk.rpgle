**FREE
//=====================================================================
// SEEU module SEEUBLK - block structure, indent, outline
// (bound into program SEEU; shared declarations in seeu.rpgleinc)
//=====================================================================
ctl-opt nomain option(*srcstmt:*nodebugio) bnddir('QC2LE')
        stgmdl(*teraspace) alloc(*teraspace) ccsid(*char: *jobrun);
/copy seeu.rpgleinc

//--- declarations used only in this module --------------------------
dcl-c ATRQ x'30';
dcl-s capBS int(10) inz(0);
dcl-s nBE int(10);
dcl-s hlIdx int(10) dim(200);
dcl-s beLine int(10) dim(100);
dcl-s beMsg varchar(132) dim(100);
// outline
dcl-ds OL qualified dim(1000);
  grp int(10);
  lvl int(10);
  nm varchar(64);
  det varchar(120);
  idx int(10);
end-ds;
dcl-s nOL int(10);
// indicators: every reference (code like 50, LR, KC; S = set, T = tested)
dcl-s irNm char(2) dim(9999);
dcl-s irIdx int(10) dim(9999);
dcl-s irK char(1) dim(9999);
dcl-s nIR int(10);

//=====================================================================
// structure of RPG IV source: blocks (IF ... ENDIF), indentation,
// Enter that opens a new line in free-form code, F18 match, outline
//=====================================================================

// role of a free-form statement: O opens a block, M is in the middle
// (ELSE, WHEN, ON-ERROR...), C closes it; typ names the kind of block
dcl-proc blkFree;
  dcl-pi *n;
    stmt varchar(4096) const;
    role char(1);
    typ char(4);
  end-pi;
  dcl-s w varchar(64);
  dcl-s u varchar(4100);
  role = ' ';
  typ = '';
  w = firstWord(stmt);
  select;
  when w = 'IF';
    role = 'O';
    typ = 'IF';
  when w = 'DOW' or w = 'DOU';
    role = 'O';
    typ = 'DO';
  when w = 'FOR' or w = 'FOR-EACH';
    role = 'O';
    typ = 'FOR';
  when w = 'SELECT';
    role = 'O';
    typ = 'SL';
  when w = 'MONITOR';
    role = 'O';
    typ = 'MON';
  when w = 'BEGSR';
    role = 'O';
    typ = 'SR';
  when w = 'DCL-PROC';
    role = 'O';
    typ = 'PROC';
  when w = 'DCL-PI' or w = 'DCL-PR' or w = 'DCL-DS' or w = 'DCL-ENUM';
    typ = %subst(w: 5);
    u = ' ' + up(stmt) + ' ';
    if %scan('END-' + %trim(typ): u) > 0;
      typ = '';
    elseif typ = 'DS' and (%scan('LIKEDS(': u) > 0 or
                           %scan('LIKEREC(': u) > 0);
      typ = '';
    else;
      role = 'O';
    endif;
  when w = 'ELSE' or w = 'ELSEIF';
    role = 'M';
    typ = 'IF';
  when w = 'WHEN' or w = 'WHEN-IS' or w = 'WHEN-IN' or w = 'OTHER';
    role = 'M';
    typ = 'SL';
  when w = 'ON-ERROR' or w = 'ON-EXCP';
    role = 'M';
    typ = 'MON';
  when w = 'ON-EXIT';
    role = 'M';
    typ = 'PROC';
  when w = 'ENDIF';
    role = 'C';
    typ = 'IF';
  when w = 'ENDDO';
    role = 'C';
    typ = 'DO';
  when w = 'ENDFOR';
    role = 'C';
    typ = 'FOR';
  when w = 'ENDSL';
    role = 'C';
    typ = 'SL';
  when w = 'ENDMON';
    role = 'C';
    typ = 'MON';
  when w = 'ENDSR';
    role = 'C';
    typ = 'SR';
  when w = 'END-PROC';
    role = 'C';
    typ = 'PROC';
  when w = 'END-PI' or w = 'END-PR' or w = 'END-DS' or w = 'END-ENUM';
    role = 'C';
    typ = %subst(w: 5);
  endsl;
end-proc;

// role of a fixed-form record: C specification operation codes and
// P specifications B / E
dcl-proc blkFixed;
  dcl-pi *n;
    t varchar(4096) const;
    role char(1);
    typ char(4);
  end-pi;
  dcl-s op varchar(10);
  dcl-s p int(10);
  dcl-s c6 char(1);
  role = ' ';
  typ = '';
  c6 = up(sub(t: 6: 1));
  if sub(t: 7: 1) = '*';
    return;
  endif;
  if c6 = 'P';
    if up(sub(t: 24: 1)) = 'B';
      role = 'O';
      typ = 'PROC';
    elseif up(sub(t: 24: 1)) = 'E';
      role = 'C';
      typ = 'PROC';
    endif;
    return;
  endif;
  if c6 <> 'C';
    return;
  endif;
  op = up(%trim(sub(t: 26: 10)));
  p = %scan('(': op);
  if p > 1;
    op = %subst(op: 1: p - 1);
  endif;
  select;
  when op = 'IF' or (%len(op) = 4 and %subst(op: 1: 2) = 'IF');
    role = 'O';
    typ = 'IF';
  when op = 'DO' or (%len(op) >= 3 and (%subst(op: 1: 3) = 'DOW' or
                     %subst(op: 1: 3) = 'DOU'));
    role = 'O';
    typ = 'DO';
  when op = 'FOR';
    role = 'O';
    typ = 'FOR';
  when op = 'SELECT';
    role = 'O';
    typ = 'SL';
  when op = 'MONITOR';
    role = 'O';
    typ = 'MON';
  when op = 'BEGSR';
    role = 'O';
    typ = 'SR';
  when %len(op) >= 3 and %subst(op: 1: 3) = 'CAS';
    role = 'O';
    typ = 'CS';
  when op = 'ELSE' or op = 'ELSEIF';
    role = 'M';
    typ = 'IF';
  when op = 'WHEN' or op = 'OTHER' or
       (%len(op) = 4 and %subst(op: 1: 2) = 'WH');
    role = 'M';
    typ = 'SL';
  when op = 'ON-ERROR';
    role = 'M';
    typ = 'MON';
  when op = 'ENDIF';
    role = 'C';
    typ = 'IF';
  when op = 'ENDDO';
    role = 'C';
    typ = 'DO';
  when op = 'ENDFOR';
    role = 'C';
    typ = 'FOR';
  when op = 'ENDSL';
    role = 'C';
    typ = 'SL';
  when op = 'ENDMON';
    role = 'C';
    typ = 'MON';
  when op = 'ENDSR';
    role = 'C';
    typ = 'SR';
  when op = 'ENDCS';
    role = 'C';
    typ = 'CS';
  when op = 'END';
    role = 'C';
    typ = '*';
  endsl;
end-proc;

// names used in the messages
dcl-proc blkName;
  dcl-pi *n varchar(12);
    typ char(4) const;
  end-pi;
  select;
  when typ = 'IF';
    return 'IF';
  when typ = 'DO';
    return 'DOW/DOU';
  when typ = 'FOR';
    return 'FOR';
  when typ = 'SL' or typ = 'WH';
    return 'SELECT';
  when typ = 'MON';
    return 'MONITOR';
  when typ = 'SR';
    return 'BEGSR';
  when typ = 'PROC';
    return 'DCL-PROC';
  when typ = 'CS';
    return 'CASxx';
  endsl;
  return 'DCL-' + %trim(typ);
end-proc;

dcl-proc blkEnd;
  dcl-pi *n varchar(12);
    typ char(4) const;
  end-pi;
  select;
  when typ = 'IF';
    return 'ENDIF';
  when typ = 'DO';
    return 'ENDDO';
  when typ = 'FOR';
    return 'ENDFOR';
  when typ = 'SL' or typ = 'WH';
    return 'ENDSL';
  when typ = 'MON';
    return 'ENDMON';
  when typ = 'SR';
    return 'ENDSR';
  when typ = 'PROC';
    return 'END-PROC';
  when typ = 'CS';
    return 'ENDCS';
  endsl;
  return 'END-' + %trim(typ);
end-proc;

dcl-proc blkErr;
  dcl-pi *n;
    i int(10) const;
    m varchar(132) const;
  end-pi;
  if nBE < %elem(beLine);
    nBE += 1;
    beLine(nBE) = i;
    beMsg(nBE) = m;
  endif;
end-proc;

// make room for the structure of every record
dcl-proc bsEnsure;
  dcl-s need int(10);
  need = nL + 2;
  if need <= capBS;
    return;
  endif;
  need = need + 1000;
  if pBS = *null;
    pBS = %alloc(need * %size(BS_t));
  else;
    pBS = %realloc(pBS: need * %size(BS_t));
  endif;
  capBS = need;
end-proc;

// the statement that starts at record i (code of the following free
// records up to the semicolon, at most 20 records)
dcl-proc stmtFrom export;
  dcl-pi *n varchar(4096);
    i int(10) const;
    ff ind const;
  end-pi;
  dcl-s r varchar(4096);
  dcl-s code varchar(4096);
  dcl-s j int(10);
  dcl-s k char(1);
  dcl-s n int(10);
  r = '';
  j = i;
  n = 0;
  dow j <= nL and n < 20;
    if LN(j).kind = ' ';
      k = r4Kind(j: ff: code);
      if k = 'F';
        if %len(r) + %len(code) < 4000;
          r += ' ' + code;
        endif;
        if endsStmt(code);
          leave;
        endif;
        n += 1;
      elseif k <> 'B' and k <> 'C';
        leave;
      endif;
    endif;
    j += 1;
  enddo;
  return %trim(r);
end-proc;

// analyse the blocks of the whole member: BS(i) for every record,
// errors in beLine / beMsg
dcl-proc blkScan export;
  dcl-s ff ind;
  dcl-s ctd int(10);
  dcl-s i int(10);
  dcl-s k char(1);
  dcl-s code varchar(4096);
  dcl-s role char(1);
  dcl-s typ char(4);
  dcl-s cont ind;
  dcl-s first int(10);
  dcl-s depth int(10);
  dcl-s stL int(10) dim(200);
  dcl-s stT char(4) dim(200);
  dcl-s stLast int(10) dim(200);
  dcl-s j int(10);
  dcl-s found int(10);
  nBE = 0;
  bsEnsure();
  ff = isFF();
  ctd = ctdStart(ff);
  depth = 0;
  cont = *off;
  first = 0;
  for i = 1 to nL;
    clear BS(i);
    if depth > 0;
      BS(i).encl = stL(depth);
    endif;
    BS(i).lvl = depth;
    if LN(i).kind <> ' ' or i >= ctd;
      BS(i).dAfter = depth;
      iter;
    endif;
    if i = 1 and ff;
      BS(i).knd = 'D';
      BS(i).dAfter = depth;
      iter;
    endif;
    k = r4Kind(i: ff: code);
    role = ' ';
    typ = '';
    select;
    when k = 'B';
      BS(i).knd = 'B';
    when k = 'C';
      BS(i).knd = 'C';
    when k = 'D';
      BS(i).knd = 'D';
    when k = 'F';
      if cont;
        BS(i).knd = 'K';
        BS(i).first = first;
        BS(i).lvl = BS(first).lvl;
      else;
        BS(i).knd = 'S';
        first = i;
        BS(i).first = i;
        blkFree(stmtFrom(i: ff): role: typ);
      endif;
      cont = not endsStmt(code);
    when k = 'X';
      cont = *off;
      BS(i).knd = 'X';
      blkFixed(lnGet(i): role: typ);
    other;
      cont = *off;
    endsl;
    BS(i).role = role;
    BS(i).typ = typ;
    // the block stack
    select;
    when role = 'O' and typ = 'CS' and depth > 0 and stT(depth) = 'CS';
      // the next CASxx of the same group
      BS(i).role = 'M';
      BS(stLast(depth)).mate = i;
      stLast(depth) = i;
      BS(i).lvl = depth - 1;
    when role = 'O';
      BS(i).lvl = depth;
      if depth < %elem(stL);
        depth += 1;
        stL(depth) = i;
        stT(depth) = typ;
        stLast(depth) = i;
      endif;
    when role = 'M' and typ = 'SL';
      if depth > 0 and stT(depth) = 'WH';
        depth -= 1;
      endif;
      if depth > 0 and stT(depth) = 'SL';
        BS(stLast(depth)).mate = i;
        stLast(depth) = i;
        BS(i).lvl = depth;
        if depth < %elem(stL);
          depth += 1;
          stL(depth) = i;
          stT(depth) = 'WH';
          stLast(depth) = i;
        endif;
      else;
        blkErr(i: 'WHEN or OTHER is not inside a SELECT group.');
      endif;
    when role = 'M';
      if depth > 0 and stT(depth) = typ;
        BS(stLast(depth)).mate = i;
        stLast(depth) = i;
        BS(i).lvl = depth - 1;
      else;
        blkErr(i: 'This operation is not inside a ' + blkName(typ) +
                  ' group.');
      endif;
    when role = 'C';
      if typ = 'SL' and depth > 0 and stT(depth) = 'WH';
        depth -= 1;
      endif;
      if typ = '*' and depth > 0 and stT(depth) = 'WH';
        depth -= 1;
      endif;
      found = 0;
      for j = depth downto 1;
        if stT(j) = typ or (typ = '*' and (stT(j) = 'IF' or stT(j) = 'DO'
           or stT(j) = 'FOR' or stT(j) = 'SL' or stT(j) = 'CS'));
          found = j;
          leave;
        endif;
        // a procedure or a subroutine is not crossed
        if stT(j) = 'PROC' or stT(j) = 'SR';
          leave;
        endif;
      endfor;
      if found = 0;
        if typ = '*';
          blkErr(i: 'END has no group to close.');
        else;
          blkErr(i: blkEnd(typ) + ' has no matching ' + blkName(typ) +
                    '.');
        endif;
      else;
        for j = depth downto found + 1;
          if stT(j) <> 'WH';
            blkErr(stL(j): blkName(stT(j)) + ' is not closed: ' +
                   blkEnd(stT(j)) + ' is missing before record ' +
                   %trim(seqTxt(i)) + '.');
          endif;
        endfor;
        depth = found;
        BS(stLast(depth)).mate = i;
        BS(i).mate = stL(depth);
        depth -= 1;
        BS(i).lvl = depth;
      endif;
    endsl;
    BS(i).dAfter = depth;
  endfor;
  for j = depth downto 1;
    if stT(j) <> 'WH';
      blkErr(stL(j): blkName(stT(j)) + ' is not closed: ' +
             blkEnd(stT(j)) + ' is missing.');
    endif;
  endfor;
end-proc;

// first character that is not blank (0 for a blank record)
dcl-proc firstCol export;
  dcl-pi *n int(10);
    i int(10) const;
  end-pi;
  dcl-s t varchar(4096);
  t = lnGet(i);
  if %len(t) = 0;
    return 0;
  endif;
  return %check(' ': t);
end-proc;

// where free-form code starts: 1 in **FREE, 8 in fixed-form source
dcl-proc freeBase;
  dcl-pi *n int(10);
  end-pi;
  if S.lang <> 'R4' or isFF();
    return 1;
  endif;
  return 8;
end-proc;

dcl-proc indentCol;
  dcl-pi *n int(10);
    lvl int(10) const;
  end-pi;
  return freeBase() + lvl * D.indw;
end-proc;

// move the text of a record so that it starts in column col
dcl-proc moveTo;
  dcl-pi *n ind;
    i int(10) const;
    col int(10) const;
  end-pi;
  dcl-s t varchar(4096);
  dcl-s n varchar(4096);
  dcl-s c int(10);
  t = lnGet(i);
  c = firstCol(i);
  if c = 0 or c = col or col < 1;
    return *on;
  endif;
  n = blanks(col - 1) + %subst(t: c);
  n = %trimr(n);
  // fixed-form source: free-form code must stay within 8-80
  if S.lang = 'R4' and not isFF() and (%len(n) > 80 or col < 8);
    return *off;
  endif;
  if not S.stmf and S.maxLen > 0 and %len(n) > S.maxLen;
    return *off;
  endif;
  lnSet(i: n);
  touch(i);
  return *on;
end-proc;

// is record i free-form code (or text) where Enter opens a new line?
dcl-proc freeCtx export;
  dcl-pi *n ind;
    i int(10) const;
  end-pi;
  dcl-s ff ind;
  dcl-s k char(1);
  dcl-s code varchar(4096);
  dcl-s j int(10);
  if S.lang = 'SQL' or S.lang = 'TXT';
    return *on;
  endif;
  if S.lang <> 'R4';
    return *off;
  endif;
  ff = isFF();
  if i >= ctdStart(ff);
    return *off;
  endif;
  if ff;
    return *on;
  endif;
  // fixed-form source: free-form code, or a blank or comment record
  // in the middle of free-form code
  j = i;
  dow j >= 1;
    if LN(j).kind = ' ';
      k = r4Kind(j: ff: code);
      if k = 'F';
        return *on;
      endif;
      if k = 'D';
        return up(%trim(code)) = '/FREE';
      endif;
      if k = 'X' or k = 'E';
        return *off;
      endif;
      if k = 'C' and sub(lnGet(j): 7: 1) = '*';
        return *off;
      endif;
    endif;
    j -= 1;
  enddo;
  return *off;
end-proc;

//---------------------------------------------------------------------
// INDENT command: free-form code re-indented by its block level
//---------------------------------------------------------------------
dcl-proc doIndent export;
  dcl-pi *n;
    stepTxt varchar(160) const;
  end-pi;
  dcl-s i int(10);
  dcl-s j int(10);
  dcl-s tgt int(10);
  dcl-s delta int(10);
  dcl-s cur int(10);
  dcl-s nMoved int(10);
  dcl-s nSkip int(10);
  dcl-s keep int(10);
  dcl-s t varchar(4096);
  if S.lang <> 'R4';
    msg = 'INDENT works on RPG IV source.';
    return;
  endif;
  if S.browse;
    msg = 'A browse session cannot be changed.';
    return;
  endif;
  keep = D.indw;
  if stepTxt <> '';
    if not isNum(stepTxt) or toInt(stepTxt: 0) < 1 or
       toInt(stepTxt: 0) > 8;
      msg = 'Type INDENT or INDENT n, with n from 1 to 8 columns.';
      return;
    endif;
    D.indw = toInt(stepTxt: 2);
  elseif D.indw = 0;
    D.indw = 2;
  endif;
  blkScan();
  nMoved = 0;
  nSkip = 0;
  for i = 1 to nL;
    if BS(i).knd = 'S';
      cur = firstCol(i);
      tgt = indentCol(BS(i).lvl);
      delta = tgt - cur;
      if delta = 0;
        iter;
      endif;
      t = lnGet(i);
      if moveTo(i: tgt);
        if lnGet(i) <> t;
          nMoved += 1;
        endif;
        // continuation records move with the first one
        for j = i + 1 to nL;
          if BS(j).knd = 'S' or BS(j).knd = 'X' or BS(j).knd = 'D';
            leave;
          endif;
          if BS(j).knd = 'K' and BS(j).first = i;
            cur = firstCol(j);
            if cur > 0 and cur + delta >= freeBase();
              t = lnGet(j);
              if moveTo(j: cur + delta);
                if lnGet(j) <> t;
                  nMoved += 1;
                endif;
              else;
                nSkip += 1;
              endif;
            endif;
          endif;
        endfor;
      else;
        nSkip += 1;
      endif;
    elseif BS(i).knd = 'C' and freeComment(i);
      t = lnGet(i);
      if moveTo(i: indentCol(BS(i).lvl)) and lnGet(i) <> t;
        nMoved += 1;
      endif;
    endif;
  endfor;
  if stepTxt <> '';
    rcSave();
  else;
    D.indw = keep;
  endif;
  if D.indw = 0;
    D.indw = keep;
  endif;
  if nMoved = 0;
    msg = 'INDENT: the free-form code is already indented.';
  else;
    msg = 'INDENT: ' + nRecs(nMoved) + ' moved.';
  endif;
  if nSkip > 0;
    msg += ' ' + nRecs(nSkip) + ' would pass position 80 and stayed.';
  endif;
  if nBE > 0;
    msg += ' The blocks are not balanced (CHECK shows where).';
  endif;
end-proc;

// a // comment of free-form code
dcl-proc freeComment;
  dcl-pi *n ind;
    i int(10) const;
  end-pi;
  dcl-s t varchar(4096);
  t = %trim(lnGet(i));
  if %len(t) < 2 or %subst(t: 1: 2) <> '//';
    return *off;
  endif;
  if isFF();
    return *on;
  endif;
  return firstCol(i) >= 8 and sub(lnGet(i): 6: 2) = '  ';
end-proc;

//---------------------------------------------------------------------
// a closing or middle operation typed on a record goes back to the
// level of its block (ENDIF under its IF), like RDi
//---------------------------------------------------------------------
dcl-proc autoDedent export;
  dcl-s i int(10);
  dcl-s any ind;
  dcl-s w varchar(64);
  if D.indw = 0 or S.lang <> 'R4' or S.browse;
    return;
  endif;
  any = *off;
  for i = 1 to nL;
    if LN(i).flag = 'K' and LN(i).kind = ' ';
      w = firstWord(lnGet(i));
      if %len(w) >= 3 and (%subst(w: 1: 3) = 'END' or w = 'ELSE' or
         w = 'ELSEIF' or w = 'WHEN' or w = 'WHEN-IS' or w = 'WHEN-IN' or
         w = 'OTHER' or w = 'ON-ERROR' or w = 'ON-EXIT' or w = 'ON-EXCP');
        any = *on;
        leave;
      endif;
    endif;
  endfor;
  if not any;
    return;
  endif;
  blkScan();
  for i = 1 to nL;
    if LN(i).flag = 'K' and LN(i).kind = ' ' and BS(i).knd = 'S' and
       (BS(i).role = 'C' or BS(i).role = 'M');
      moveTo(i: indentCol(BS(i).lvl));
    endif;
  endfor;
end-proc;

//---------------------------------------------------------------------
// Enter in free-form code: a new line, like RDi
//   cursor after the text       -> a new empty record below
//   cursor inside the text      -> the record is split there
//   cursor before the text      -> a blank record above
// the new record is indented for the block it is in
//---------------------------------------------------------------------
dcl-proc enterLine export;
  dcl-pi *n ind;
    i int(10) const;
    pos int(10) const;
    typed ind const;
  end-pi;
  dcl-s t varchar(4096);
  dcl-s head varchar(4096);
  dcl-s tail varchar(4096);
  dcl-s fc int(10);
  dcl-s col int(10);
  dcl-s ni int(10);
  dcl-s code varchar(4096);
  if S.browse or i < 1 or i > nL or LN(i).kind <> ' ';
    return *off;
  endif;
  if not freeCtx(i);
    return *off;
  endif;
  t = lnGet(i);
  fc = firstCol(i);
  // the column of the new record
  col = newLineCol(i);
  if not typed and fc > 0 and pos > 0 and pos <= fc and
     pos >= freeBase();
    // before the text: a blank record above, the cursor stays on it
    if not lnIns(i: 1);
      return *off;
    endif;
    lnSet(i: '');
    touch(i);
    seqAssign(i: 1);
    S.csrIdx = i + 1;
    S.csrCol = fc;
    return *on;
  endif;
  if not typed and fc > 0 and pos > fc and pos <= %len(%trimr(t));
    // inside the text: split
    head = %trimr(%subst(t: 1: pos - 1));
    tail = %triml(%subst(t: pos));
    lnSet(i: head);
    touch(i);
    // the column follows the first part (a statement that goes on is
    // continued one step further in)
    col = newLineCol(i);
    if not lnIns(i + 1: 1);
      return *off;
    endif;
    ni = i + 1;
    lnSet(ni: blanks(col - 1) + tail);
    touch(ni);
    seqAssign(ni: 1);
    // a split that leaves ENDIF on the new record puts it under its IF
    if D.indw > 0 and S.lang = 'R4';
      blkScan();
      if BS(ni).knd = 'S' and (BS(ni).role = 'C' or BS(ni).role = 'M');
        moveTo(ni: indentCol(BS(ni).lvl));
      endif;
    endif;
    col = firstCol(ni);
  else;
    // after the text: a new empty record (it goes away if nothing is
    // typed in it)
    insTemp(i + 1: 1: 'J': '');
    ni = i + 1;
  endif;
  S.csrIdx = ni;
  S.csrCol = col;
  if col < S.left or col > S.left + W - 1;
    S.left = %max(1: col - 10);
  endif;
  if ni >= advance(S.top: dRows);
    S.top = advance(S.top: 1);
  endif;
  return *on;
end-proc;

// column of a record that follows record i
dcl-proc newLineCol;
  dcl-pi *n int(10);
    i int(10) const;
  end-pi;
  dcl-s fc int(10);
  dcl-s code varchar(4096);
  dcl-s k char(1);
  fc = firstCol(i);
  if S.lang <> 'R4' or D.indw = 0;
    if fc = 0;
      return freeBase();
    endif;
    return fc;
  endif;
  blkScan();
  // inside a statement that goes on: one step more than its start
  if (BS(i).knd = 'S' or BS(i).knd = 'K');
    k = r4Kind(i: isFF(): code);
    if not endsStmt(code);
      return firstCol(BS(i).first) + D.indw;
    endif;
  endif;
  return indentCol(BS(i).dAfter);
end-proc;

//---------------------------------------------------------------------
// F18: from a block operation to its partner, from any other record
// to the start of the block it is in
//---------------------------------------------------------------------
dcl-proc doMatch export;
  dcl-pi *n;
    i int(10) const;
  end-pi;
  dcl-s tgt int(10);
  dcl-s st int(10);
  if S.lang <> 'R4';
    msg = 'F18 (match) works on RPG IV source.';
    return;
  endif;
  if i < 1 or i > nL;
    msg = 'Put the cursor on a record, then press F18.';
    return;
  endif;
  blkScan();
  st = i;
  if BS(i).knd = 'K';
    st = BS(i).first;
  endif;
  if BS(st).role <> ' ';
    tgt = BS(st).mate;
    if tgt = 0;
      msg = 'This ' + blkName(BS(st).typ) + ' group has no end: ' +
            blkEnd(BS(st).typ) + ' is missing.';
      return;
    endif;
  else;
    tgt = BS(st).encl;
    if tgt = 0;
      msg = 'This record is not inside an IF, DO, SELECT, MONITOR, ' +
            'subroutine or procedure.';
      return;
    endif;
  endif;
  S.csrIdx = tgt;
  S.csrCol = %max(firstCol(tgt): 1);
  showIdx(tgt);
  hlGroup(tgt);
  msg = 'Record ' + %trim(seqTxt(tgt)) + ': ' +
        %trim(sub(%trim(lnGet(tgt)): 1: 60));
end-proc;

// the records of the group record x belongs to (its start, the middle
// operations and its end) are shown bright; x is underlined
dcl-proc hlGroup;
  dcl-pi *n;
    x int(10) const;
  end-pi;
  dcl-s y int(10);
  dcl-s o int(10);
  dcl-s n int(10);
  hlN = 0;
  hlTgt = x;
  if x < 1 or x > nL;
    return;
  endif;
  // the start: follow the chain to the end, whose partner is the start
  o = 0;
  if BS(x).role = 'O';
    o = x;
  else;
    y = x;
    n = 0;
    dow y > 0 and n < 5000;
      if BS(y).role = 'C';
        o = BS(y).mate;
        leave;
      endif;
      y = BS(y).mate;
      n += 1;
    enddo;
  endif;
  if o < 1;
    hlN = 1;
    hlIdx(1) = x;
    return;
  endif;
  // from the start along the chain to the end
  y = o;
  dow y > 0 and hlN < %elem(hlIdx);
    hlN += 1;
    hlIdx(hlN) = y;
    if BS(y).role = 'C';
      leave;
    endif;
    y = BS(y).mate;
  enddo;
end-proc;

// display attribute of the F18 group (session default Match highlight)
//   1 bright        white, the target white underlined
//   2 underline     white underlined, the target white reverse
//   3 reverse       green reverse, the target white reverse
//   4 turquoise     turquoise underlined, the target turquoise reverse
dcl-proc mhlAttr export;
  dcl-pi *n char(1);
    target ind const;
  end-pi;
  select;
  when D.mhl = '2';
    if target;
      return x'23';
    endif;
    return x'26';
  when D.mhl = '3';
    if target;
      return x'23';
    endif;
    return x'21';
  when D.mhl = '4';
    if target;
      return x'35';
    endif;
    return x'34';
  endsl;
  if target;
    return x'26';
  endif;
  return x'22';
end-proc;

dcl-proc isHl export;
  dcl-pi *n ind;
    i int(10) const;
  end-pi;
  dcl-s k int(10);
  for k = 1 to hlN;
    if hlIdx(k) = i;
      return *on;
    endif;
  endfor;
  return *off;
end-proc;

// make record i visible, leaving it where it is when it already is
dcl-proc showIdx export;
  dcl-pi *n;
    i int(10) const;
  end-pi;
  if i >= S.top and i < advance(S.top: dRows);
    return;
  endif;
  S.top = back(i: 3);
end-proc;

// CHECK: the blocks too
dcl-proc blkCheck export;
  dcl-pi *n int(10);
  end-pi;
  dcl-s k int(10);
  dcl-s n int(10);
  if S.lang <> 'R4';
    return 0;
  endif;
  blkScan();
  n = 0;
  for k = 1 to nBE;
    if beLine(k) >= 1 and beLine(k) <= nL and LN(beLine(k)).mlen = 0;
      lnSetMsg(beLine(k): beMsg(k));
      n += 1;
    endif;
  endfor;
  return n;
end-proc;

//=====================================================================
// Outline (F6): the parts of the source, like the RDi outline view
//=====================================================================
dcl-proc olAdd;
  dcl-pi *n;
    grp int(10) const;
    lvl int(10) const;
    nm varchar(64) const;
    det varchar(120) const;
    i int(10) const;
  end-pi;
  if nOL >= %elem(OL);
    return;
  endif;
  nOL += 1;
  OL(nOL).grp = grp;
  OL(nOL).lvl = lvl;
  OL(nOL).nm = nm;
  OL(nOL).det = det;
  OL(nOL).idx = i;
end-proc;

// the text after the name of a free-form declaration, tidied up
dcl-proc declRest;
  dcl-pi *n varchar(120);
    st varchar(4096) const;
  end-pi;
  dcl-s t varchar(4096);
  dcl-s p int(10);
  t = %trim(st);
  // drop the keyword and the name
  p = %scan(' ': t);
  if p = 0;
    return '';
  endif;
  t = %triml(%subst(t: p));
  p = %scan(' ': t);
  if p = 0;
    return '';
  endif;
  t = %triml(%subst(t: p));
  if %len(t) > 0 and %subst(t: %len(t): 1) = ';';
    t = %trimr(%subst(t: 1: %len(t) - 1));
  endif;
  dow %scan('  ': t) > 0;
    t = %replace(' ': t: %scan('  ': t): 2);
  enddo;
  return sub(t: 1: 120);
end-proc;

// the second word of a statement as written (the name)
dcl-proc word2 export;
  dcl-pi *n varchar(64);
    st varchar(4096) const;
  end-pi;
  dcl-s t varchar(4096);
  dcl-s p int(10);
  dcl-s e int(10);
  t = %trim(st);
  p = %scan(' ': t);
  if p = 0;
    return '';
  endif;
  t = %triml(%subst(t: p));
  e = %check(UPPERS + LOWERS + DIGITS + NAMEX + '*': t);
  if e = 0;
    e = %len(t) + 1;
  endif;
  if e <= 1;
    return '';
  endif;
  return %subst(t: 1: %min(e - 1: 64));
end-proc;

// fixed D specification: definition type and a short description
dcl-proc dSpecDet;
  dcl-pi *n varchar(120);
    t varchar(4096) const;
  end-pi;
  dcl-s r varchar(120);
  dcl-s lnTx varchar(10);
  dcl-s ty char(1);
  dcl-s dc varchar(4);
  dcl-s kw varchar(40);
  lnTx = %trim(sub(t: 33: 7));
  ty = sub(t: 40: 1);
  dc = %trim(sub(t: 41: 2));
  kw = %trim(sub(t: 44: 37));
  r = '';
  if lnTx <> '' or ty <> ' ';
    r = lnTx + ty;
    if dc <> '';
      r += ' ' + dc;
    endif;
  endif;
  if kw <> '';
    if r <> '';
      r += '  ';
    endif;
    r += kw;
  endif;
  return r;
end-proc;

// fill OL with the parts of RPG IV source
dcl-proc olRpg;
  dcl-s ff ind;
  dcl-s ctd int(10);
  dcl-s i int(10);
  dcl-s k char(1);
  dcl-s code varchar(4096);
  dcl-s st varchar(4096);
  dcl-s w varchar(64);
  dcl-s nm varchar(64);
  dcl-s t varchar(4096);
  dcl-s c6 char(1);
  dcl-s dt varchar(2);
  dcl-s inProc int(10);
  dcl-s inSr int(10);
  dcl-s mainDone ind;
  dcl-s longNm varchar(64);
  dcl-s op varchar(10);
  dcl-s u varchar(4096);
  dcl-s p int(10);
  dcl-s procOl int(10);
  ff = isFF();
  ctd = ctdStart(ff);
  blkScan();
  procOl = 0;
  inProc = 0;
  inSr = 0;
  mainDone = *off;
  longNm = '';
  for i = 1 to nL;
    if LN(i).kind <> ' ';
      iter;
    endif;
    if i >= ctd;
      olAdd(11: 0: 'Compile-time data': '': i);
      leave;
    endif;
    // the procedure or subroutine the record is in
    if BS(i).knd = 'S' or BS(i).knd = 'X';
      if BS(i).role = 'C' and BS(i).typ = 'PROC';
        inProc = 0;
      elseif BS(i).role = 'C' and BS(i).typ = 'SR';
        inSr = 0;
      endif;
    endif;
    k = r4Kind(i: ff: code);
    if k = 'F' and BS(i).knd = 'S';
      st = stmtFrom(i: ff);
      w = firstWord(st);
      nm = word2(st);
      select;
      when w = 'CTL-OPT';
        olAdd(1: 0: 'CTL-OPT': declRest('x ' + st): i);
      when w = 'DCL-F' and inProc = 0;
        olAdd(2: 0: nm: declRest(st): i);
      when w = 'DCL-C' and inProc = 0;
        olAdd(3: 0: nm: declRest(st): i);
      when w = 'DCL-S' and inProc = 0;
        olAdd(4: 0: nm: declRest(st): i);
      when w = 'DCL-DS' and inProc = 0;
        olAdd(5: 0: nm: declRest(st): i);
      when w = 'DCL-PR';
        olAdd(6: 0: nm: declRest(st): i);
      when w = 'DCL-PROC';
        inProc = i;
        olAdd(9: 0: nm: declRest(st): i);
        procOl = nOL;
      when w = 'DCL-PI' and inProc > 0 and procOl > 0;
        // what the procedure returns
        t = declRest(st);
        if t <> '' and OL(procOl).det = '';
          OL(procOl).det = 'returns ' + t;
        endif;
      when w = 'BEGSR';
        inSr = i;
        if inProc > 0;
          olAdd(9: 1: nm: 'subroutine': i);
        else;
          olAdd(8: 0: nm: '': i);
        endif;
      when w = 'EXEC';
        u = up(st);
        p = %scan(' CURSOR ': u + ' ');
        if %scan('DECLARE ': u) > 0 and p > 0;
          t = %trim(%subst(st: %scan('DECLARE ': u) + 8));
          nm = word2('x ' + t);
          olAdd(10: 0: nm: sub(%trim(%subst(st: p + 1)): 1: 120): i);
        endif;
      when inProc = 0 and inSr = 0 and not mainDone and
           %len(w) > 0 and not (%len(w) >= 4 and %subst(w: 1: 4) = 'DCL-')
           and not (%len(w) >= 4 and %subst(w: 1: 4) = 'END-') and
           not inDecl(i);
        mainDone = *on;
        olAdd(7: 0: 'Main procedure': 'first statement: ' +
              sub(%trim(st): 1: 80): i);
      endsl;
      iter;
    endif;
    if k <> 'X';
      iter;
    endif;
    t = lnGet(i);
    c6 = up(sub(t: 6: 1));
    nm = %trim(sub(t: 7: 15));
    // a long name ends with ... and goes on in the next record
    if %len(nm) > 3 and %subst(nm: %len(nm) - 2: 3) = '...';
      longNm += %subst(nm: 1: %len(nm) - 3);
      iter;
    endif;
    if longNm <> '';
      nm = longNm + nm;
      longNm = '';
    endif;
    select;
    when c6 = 'H';
      olAdd(1: 0: 'H specification': %trim(sub(t: 7: 74)): i);
    when c6 = 'F' and nm <> '';
      nm = %trim(sub(t: 7: 10));
      olAdd(2: 0: nm: %trim(sub(t: 17: 1)) + ' ' + %trim(sub(t: 36: 7)) +
            '  ' + %trim(sub(t: 44: 37)): i);
    when c6 = 'D' and nm <> '';
      dt = up(sub(t: 24: 2));
      select;
      when dt = 'C ';
        if inProc = 0;
          olAdd(3: 0: nm: %trim(sub(t: 44: 37)): i);
        endif;
      when dt = 'S ';
        if inProc = 0;
          olAdd(4: 0: nm: dSpecDet(t): i);
        endif;
      when dt = 'DS';
        if inProc = 0;
          olAdd(5: 0: nm: dSpecDet(t): i);
        endif;
      when dt = 'PR';
        olAdd(6: 0: nm: dSpecDet(t): i);
      endsl;
    when c6 = 'P' and up(sub(t: 24: 1)) = 'B';
      inProc = i;
      olAdd(9: 0: nm: %trim(sub(t: 44: 37)): i);
    when c6 = 'C';
      op = up(%trim(sub(t: 26: 10)));
      if op = 'BEGSR';
        inSr = i;
        nm = %trim(sub(t: 12: 14));
        if inProc > 0;
          olAdd(9: 1: nm: 'subroutine': i);
        else;
          olAdd(8: 0: nm: '': i);
        endif;
      elseif inProc = 0 and inSr = 0 and not mainDone and op <> '' and
             op <> 'ENDSR';
        mainDone = *on;
        olAdd(7: 0: 'Main procedure': 'first calculation: ' + op: i);
      endif;
    endsl;
  endfor;
  // the indicators
  indOutline(ff: ctd);
end-proc;

// is record i a subfield or a parameter (inside DCL-DS, DCL-PR...)?
dcl-proc inDecl export;
  dcl-pi *n ind;
    i int(10) const;
  end-pi;
  dcl-s e int(10);
  e = BS(i).encl;
  if e < 1;
    return *off;
  endif;
  return BS(e).typ = 'DS' or BS(e).typ = 'PR' or BS(e).typ = 'PI' or
         BS(e).typ = 'ENUM';
end-proc;

// fill OL with the parts of CL source
dcl-proc olCl;
  dcl-s i int(10);
  dcl-s j int(10);
  dcl-s st varchar(4096);
  dcl-s pc varchar(4096);
  dcl-s w varchar(64);
  dcl-s lab varchar(64);
  dcl-s u varchar(4096);
  dcl-s p int(10);
  dcl-s e int(10);
  dcl-s nm varchar(64);
  i = 1;
  dow i <= nL;
    if LN(i).kind <> ' ';
      i += 1;
      iter;
    endif;
    // the statement with its continuation records
    st = '';
    j = i;
    dow j <= nL;
      pc = clStrip(lnGet(j));
      if %len(pc) > 0 and (%subst(pc: %len(pc): 1) = '+' or
         %subst(pc: %len(pc): 1) = '-');
        st += %subst(pc: 1: %len(pc) - 1);
        if j = nL;
          leave;
        endif;
        j += 1;
      else;
        st += pc;
        leave;
      endif;
    enddo;
    st = %trim(st);
    w = firstWord(st);
    lab = '';
    if %len(w) > 0 and %len(st) > %len(w) and
       %subst(st: %len(w) + 1: 1) = ':';
      lab = w;
      st = %trim(%subst(st: %len(w) + 2));
      w = firstWord(st);
      olAdd(8: 0: lab: sub(st: 1: 100): i);
    endif;
    u = up(st);
    select;
    when w = 'PGM';
      olAdd(1: 0: 'PGM': sub(%trim(%subst(st: 4)): 1: 100): i);
    when w = 'DCLF';
      p = %scan('FILE(': u);
      if p > 0;
        e = %scan(')': u: p);
        nm = %subst(st: p + 5: %max(e - p - 5: 0));
      else;
        nm = word2(st);
      endif;
      olAdd(2: 0: nm: sub(%trim(%subst(st: 5)): 1: 100): i);
    when w = 'DCL';
      p = %scan('&': st);
      if p > 0;
        e = %check(UPPERS + LOWERS + DIGITS + '&' + NAMEX: st: p);
        if e = 0;
          e = %len(st) + 1;
        endif;
        nm = %subst(st: p: e - p);
      else;
        nm = '?';
      endif;
      olAdd(4: 0: nm: sub(%trim(%subst(st: 4)): 1: 100): i);
    when w = 'SUBR';
      p = %scan('SUBR(': u);
      if p > 0;
        e = %scan(')': u: p);
        nm = %subst(st: p + 5: %max(e - p - 5: 0));
      else;
        nm = word2(st);
      endif;
      olAdd(8: 0: nm: 'subroutine': i);
    endsl;
    i = j + 1;
  enddo;
end-proc;

dcl-proc olGroup;
  dcl-pi *n varchar(30);
    g int(10) const;
  end-pi;
  if S.lang = 'CLP' or S.lang = 'CLE';
    select;
    when g = 1;
      return 'Program';
    when g = 2;
      return 'Files';
    when g = 4;
      return 'Variables';
    when g = 8;
      return 'Labels and subroutines';
    endsl;
  endif;
  select;
  when g = 1;
    return 'Control options';
  when g = 2;
    return 'Files';
  when g = 3;
    return 'Constants';
  when g = 4;
    return 'Standalone fields';
  when g = 5;
    return 'Data structures';
  when g = 6;
    return 'Prototypes';
  when g = 7;
    return 'Main procedure';
  when g = 8;
    return 'Subroutines';
  when g = 9;
    return 'Procedures';
  when g = 10;
    return 'SQL cursors';
  when g = 11;
    return 'Compile-time data';
  when g = 12;
    return 'Indicators';
  endsl;
  return '';
end-proc;

//---------------------------------------------------------------------
// Indicators of RPG IV source (outline group 12)
//---------------------------------------------------------------------

// a two-character indicator code: 01-99, LR, RT, MR, 1P, OV, L1-L9,
// H1-H9, U1-U8, KA-KN / KP-KY, OA-OG
dcl-proc isIndCode;
  dcl-pi *n ind;
    c varchar(2) const;
  end-pi;
  dcl-s a char(1);
  dcl-s b char(1);
  if %len(c) <> 2;
    return *off;
  endif;
  a = %subst(c: 1: 1);
  b = %subst(c: 2: 1);
  if %check(DIGITS: c) = 0;
    return c <> '00';
  endif;
  if c = 'LR' or c = 'RT' or c = 'MR' or c = '1P' or c = 'OV';
    return *on;
  endif;
  if (a = 'L' or a = 'H') and %scan(b: '123456789') > 0;
    return *on;
  endif;
  if a = 'U' and %scan(b: '12345678') > 0;
    return *on;
  endif;
  if a = 'K' and %scan(b: 'ABCDEFGHIJKLMNPQRSTUVWXY') > 0;
    return *on;
  endif;
  if a = 'O' and %scan(b: 'ABCDEFG') > 0;
    return *on;
  endif;
  return *off;
end-proc;

dcl-proc irAdd;
  dcl-pi *n;
    c varchar(2) const;
    i int(10) const;
    k char(1) const;
  end-pi;
  if nIR >= %elem(irNm) or not isIndCode(c);
    return;
  endif;
  nIR += 1;
  irNm(nIR) = c;
  irIdx(nIR) = i;
  irK(nIR) = k;
end-proc;

// code in capitals with literals blanked (and // comments cut in free
// form), so that *IN in a literal is not an indicator
dcl-proc indCln;
  dcl-pi *n varchar(4096);
    s varchar(4096) const;
    free ind const;
  end-pi;
  dcl-s u varchar(4096);
  dcl-s j int(10);
  dcl-s inq ind;
  u = up(s);
  inq = *off;
  for j = 1 to %len(u);
    if %subst(u: j: 1) = QUOTE;
      inq = not inq;
      %subst(u: j: 1) = ' ';
    elseif inq;
      %subst(u: j: 1) = ' ';
    elseif free and %subst(u: j: 1) = '/' and j < %len(u) and
           %subst(u: j + 1: 1) = '/';
      u = %subst(u: 1: j - 1);
      leave;
    endif;
  endfor;
  return u;
end-proc;

// the *INxx / *IN(nn) of cleaned code: k = the kind for all of them;
// asgn: a token that starts the text followed by = is set
dcl-proc indToks;
  dcl-pi *n;
    cu varchar(4096) const;
    i int(10) const;
    k char(1) const;
    asgn ind const;
  end-pi;
  dcl-s p int(10);
  dcl-s q int(10);
  dcl-s e int(10);
  dcl-s c varchar(2);
  dcl-s kk char(1);
  dcl-s n varchar(10);
  p = 1;
  dow p <= %len(cu) - 3;
    p = %scan('*IN': cu: p);
    if p = 0;
      leave;
    endif;
    q = p + 3;
    c = '';
    e = 0;
    if p > 1 and isNameCh(%subst(cu: p - 1: 1));
      p = q;
      iter;
    endif;
    if q <= %len(cu) and %subst(cu: q: 1) = '(';
      // *IN(nn)
      e = %scan(')': cu: q);
      if e > q + 1;
        n = %trim(%subst(cu: q + 1: e - q - 1));
        if %len(n) >= 1 and %len(n) <= 2 and %check(DIGITS: n) = 0;
          c = %subst('0' + n: %len(n): 2);
        endif;
      endif;
    elseif q + 1 <= %len(cu) and isNameCh(%subst(cu: q: 1)) and
           isNameCh(%subst(cu: q + 1: 1)) and
           (q + 2 > %len(cu) or not isNameCh(%subst(cu: q + 2: 1)));
      // *INxx (not *INZSR or a longer name)
      c = %subst(cu: q: 2);
      e = q + 1;
    endif;
    if c <> '';
      kk = k;
      // OFLIND(*INxx) and an assignment at the start are set
      if p > 7 and %subst(cu: p - 7: 7) = 'OFLIND(';
        kk = 'S';
      elseif asgn and %trim(%subst(cu: 1: p - 1)) = '' and e < %len(cu) and
             %subst(%triml(%subst(cu: e + 1)) + ' ': 1: 1) = '=';
        kk = 'S';
      endif;
      irAdd(c: i: kk);
    endif;
    p = q;
  enddo;
end-proc;

// every indicator reference of the source into irNm / irIdx / irK
dcl-proc indScan;
  dcl-pi *n;
    ff ind const;
    ctd int(10) const;
  end-pi;
  dcl-s i int(10);
  dcl-s k char(1);
  dcl-s code varchar(4096);
  dcl-s t varchar(4096);
  dcl-s c6 char(1);
  dcl-s c7 char(1);
  dcl-s op varchar(10);
  dcl-s u varchar(4096);
  dcl-s j int(10);
  dcl-s w varchar(64);
  nIR = 0;
  for i = 1 to nL;
    if LN(i).kind <> ' ' or i >= ctd;
      iter;
    endif;
    k = r4Kind(i: ff: code);
    if k = 'F';
      u = indCln(code: *on);
      // a statement that starts here may assign: *IN50 = ... (EVAL too)
      w = '';
      if BS(i).knd = 'S';
        w = firstWord(stmtFrom(i: ff));
      endif;
      if w = 'EVAL' or w = 'EVALR';
        // drop the opcode and its extender: EVAL(H) *IN50 = ...
        u = %triml(u);
        u = %triml(%subst(u + ' ': %len(w) + 1));
        if %len(u) > 0 and %subst(u: 1: 1) = '(' and %scan(')': u) > 0;
          u = %triml(%subst(u + ' ': %scan(')': u) + 1));
        endif;
        indToks(u: i: 'T': *on);
      else;
        indToks(u: i: 'T': BS(i).knd = 'S');
      endif;
      iter;
    endif;
    if k <> 'X';
      iter;
    endif;
    t = padR(lnGet(i): 80);
    c6 = up(sub(t: 6: 1));
    c7 = sub(t: 7: 1);
    if c7 = '*' or c7 = '/';
      iter;
    endif;
    select;
    when c6 = 'C';
      if c7 = '+';
        iter;
      endif;
      // control level and conditioning: tested
      if up(sub(t: 7: 1)) = 'L' or up(sub(t: 7: 2)) = 'LR';
        irAdd(up(sub(t: 7: 2)): i: 'T');
      endif;
      irAdd(up(sub(t: 10: 2)): i: 'T');
      // resulting indicators: set
      irAdd(up(sub(t: 71: 2)): i: 'S');
      irAdd(up(sub(t: 73: 2)): i: 'S');
      irAdd(up(sub(t: 75: 2)): i: 'S');
      op = up(%trim(sub(t: 26: 10)));
      if %subst(op + '    ': 1: 4) = 'EVAL' or op = '' or
         %subst(op + '  ': 1: 2) = 'IF' or %subst(op + '   ': 1: 3) = 'DOW' or
         %subst(op + '   ': 1: 3) = 'DOU' or op = 'WHEN' or op = 'FOR' or
         %subst(op + '      ': 1: 6) = 'RETURN' or op = 'CALLP' or
         %subst(op + '      ': 1: 6) = 'ELSEIF';
        // extended factor 2
        indToks(indCln(sub(t: 36: 45): *off): i: 'T':
                %subst(op + '    ': 1: 4) = 'EVAL');
        indToks(indCln(sub(t: 12: 14): *off): i: 'T': *off);
      else;
        indToks(indCln(sub(t: 12: 14): *off): i: 'T': *off);
        indToks(indCln(sub(t: 36: 14): *off): i: 'T': *off);
        indToks(indCln(sub(t: 50: 14): *off): i: 'S': *off);
      endif;
    when c6 = 'O';
      // conditioning indicators of a record or a field
      for j = 0 to 2;
        irAdd(up(sub(t: 22 + j * 3: 2)): i: 'T');
      endfor;
    when c6 = 'I';
      if sub(t: 7: 10) <> '';
        // record identifying indicator
        irAdd(up(sub(t: 21: 2)): i: 'S');
      else;
        // field indicators
        irAdd(up(sub(t: 69: 2)): i: 'S');
        irAdd(up(sub(t: 71: 2)): i: 'S');
        irAdd(up(sub(t: 73: 2)): i: 'S');
      endif;
    when c6 = 'F';
      indToks(indCln(sub(t: 44: 37): *off): i: 'S': *off);
    endsl;
  endfor;
end-proc;

// one outline line per indicator: set / tested counts, first use
dcl-proc indOutline;
  dcl-pi *n;
    ff ind const;
    ctd int(10) const;
  end-pi;
  dcl-s dn char(2) dim(300);
  dcl-s ds int(10) dim(300);
  dcl-s dt int(10) dim(300);
  dcl-s df int(10) dim(300);
  dcl-s nd int(10);
  dcl-s j int(10);
  dcl-s m int(10);
  dcl-s x char(2);
  dcl-s y int(10);
  dcl-s sk1 char(3);
  dcl-s sk2 char(3);
  dcl-s d varchar(120);
  indScan(ff: ctd);
  nd = 0;
  for j = 1 to nIR;
    m = 0;
    for y = 1 to nd;
      if dn(y) = irNm(j);
        m = y;
        leave;
      endif;
    endfor;
    if m = 0;
      if nd >= %elem(dn);
        iter;
      endif;
      nd += 1;
      m = nd;
      dn(m) = irNm(j);
      ds(m) = 0;
      dt(m) = 0;
      df(m) = irIdx(j);
    endif;
    if irK(j) = 'S';
      ds(m) += 1;
    else;
      dt(m) += 1;
    endif;
  endfor;
  // numbered ones first, then the others, each in order
  for j = 1 to nd - 1;
    for y = j + 1 to nd;
      sk1 = '1' + dn(j);
      if %check(DIGITS: dn(j)) = 0;
        sk1 = '0' + dn(j);
      endif;
      sk2 = '1' + dn(y);
      if %check(DIGITS: dn(y)) = 0;
        sk2 = '0' + dn(y);
      endif;
      if sk2 < sk1;
        x = dn(j);
        dn(j) = dn(y);
        dn(y) = x;
        m = ds(j);
        ds(j) = ds(y);
        ds(y) = m;
        m = dt(j);
        dt(j) = dt(y);
        dt(y) = m;
        m = df(j);
        df(j) = df(y);
        df(y) = m;
      endif;
    endfor;
  endfor;
  for j = 1 to nd;
    d = 'set ' + n2s(ds(j)) + ', tested ' + n2s(dt(j));
    if %check(DIGITS: dn(j)) = 0;
      if ds(j) = 0;
        d += ' - never set';
      elseif dt(j) = 0;
        d += ' - never tested';
      endif;
    endif;
    olAdd(12: 0: '*IN' + dn(j): d: df(j));
  endfor;
end-proc;

// option 5 on an indicator: every reference; the record picked (0 =
// none)
dcl-proc indRefs;
  dcl-pi *n int(10);
    c char(2) const;
  end-pi;
  dcl-s j int(10);
  dcl-s n int(10);
  dcl-s pick int(10);
  dcl-s ri int(10) dim(2000);
  dcl-s kt varchar(7);
  plClear();
  n = 0;
  for j = 1 to nIR;
    if irNm(j) <> c or n >= %elem(ri);
      iter;
    endif;
    n += 1;
    ri(n) = irIdx(j);
    if irK(j) = 'S';
      kt = 'set';
    else;
      kt = 'tested';
    endif;
    plAdd(seqTxt(irIdx(j)) + '  ' + padR(kt: 7) + ' ' +
          sub(%trim(lnGet(irIdx(j))): 1: 100): irIdx(j));
  endfor;
  if n = 0;
    return 0;
  endif;
  pick = popList(' *IN' + c + ': ' + n2s(n) + ' reference(s) ':
                 'Enter=Go to  F1=Help  F12=Close': *on: 'SEEU/OUTLINE');
  if pick < 1 or pick > n;
    return 0;
  endif;
  return ri(pick);
end-proc;

// the outline display; *on when the editor was positioned
dcl-proc outline export;
  dcl-pi *n ind;
  end-pi;
  dcl-s g int(10);
  dcl-s k int(10);
  dcl-s n int(10);
  dcl-s cnt int(10);
  dcl-s row int(10);
  dcl-s top int(10);
  dcl-s r int(10);
  dcl-s lim int(10);
  dcl-s flt varchar(30);
  dcl-s fu varchar(30);
  dcl-s lineIdx int(10) dim(40);
  dcl-s lineKey int(10) dim(40);
  dcl-s nr int(10);
  dcl-s sel int(10);
  dcl-s opt char(1);
  dcl-s mymsg varchar(132);
  dcl-s h varchar(200);
  dcl-s nmW int(10);
  dcl-s detW int(10);
  dcl-s tgt int(10);
  dcl-s findNm varchar(64);
  dcl-s shown int(10) dim(1200);
  dcl-s nShown int(10);
  dcl-s selK int(10);
  if S.lang <> 'R4' and S.lang <> 'CLP' and S.lang <> 'CLE';
    msg = 'The outline is available for RPG IV and CL source.';
    return *off;
  endif;
  flt = '';
  top = 1;
  mymsg = '';
  dow *on;
    // what the source contains
    nOL = 0;
    if S.lang = 'R4';
      olRpg();
    else;
      olCl();
    endif;
    fu = up(flt);
    // the lines of the list: group headers and items, in group order
    nShown = 0;
    for g = 1 to 12;
      cnt = 0;
      for k = 1 to nOL;
        if OL(k).grp = g and (fu = '' or %scan(fu: up(OL(k).nm)) > 0 or
           %scan(fu: up(OL(k).det)) > 0);
          cnt += 1;
        endif;
      endfor;
      if cnt = 0;
        iter;
      endif;
      if nShown < %elem(shown);
        nShown += 1;
        shown(nShown) = -g;
      endif;
      for k = 1 to nOL;
        if OL(k).grp = g and (fu = '' or %scan(fu: up(OL(k).nm)) > 0 or
           %scan(fu: up(OL(k).det)) > 0) and nShown < %elem(shown);
          nShown += 1;
          shown(nShown) = k;
        endif;
      endfor;
    endfor;
    lim = rows - 9;
    if top > nShown;
      top = %max(1: nShown - lim + 1);
    endif;
    if top < 1;
      top = 1;
    endif;
    // the display
    geom();
    sBegin();
    h = 'Outline';
    sText(1: %max(%div(cols - %len(h): 2): 2): h: AWHT);
    if S.stmf;
      h = baseName(S.path);
    else;
      h = %trim(S.lib) + '/' + %trim(S.file) + '(' + %trim(S.mbr) + ')';
    endif;
    sText(2: %max(cols - %len(h) - 1: 2): h: AWHT);
    sText(3: 2: 'Filter  . . . .': AGRN);
    sField(3: 18: 30: flt: AGRNUL: AGRNUL: FFWALPHA);
    sText(4: 2: 'Type option, press Enter.  1=Go to  5=Go to and find ' +
          'the name (F16 = next use)': AGRN);
    nmW = 22;
    if cols >= 132;
      nmW = 30;
    endif;
    detW = cols - 16 - nmW - 2;
    sText(6: 2: 'Opt  ' + padR('Name': nmW + 2) +
          padR('Description': detW) + '   Record': AWHT);
    nr = 0;
    row = 7;
    for r = top to nShown;
      if row > rows - 3;
        leave;
      endif;
      nr += 1;
      lineKey(nr) = shown(r);
      if shown(r) < 0;
        g = -shown(r);
        cnt = 0;
        for k = r + 1 to nShown;
          if shown(k) < 0;
            leave;
          endif;
          cnt += 1;
        endfor;
        sText(row: 2: olGroup(g) + ' (' + n2s(cnt) + ')': ATRQ);
        lineIdx(nr) = 0;
      else;
        k = shown(r);
        sField(row: 3: 1: '': AGRNUL: AGRNUL: FFWALPHA);
        sText(row: 7 + OL(k).lvl * 2:
              sub(OL(k).nm: 1: nmW - OL(k).lvl * 2): AWHT);
        sText(row: 9 + nmW: sub(OL(k).det: 1: detW): AGRN);
        sText(row: cols - 8: seqTxt(OL(k).idx): AGRN);
        lineIdx(nr) = OL(k).idx;
      endif;
      row += 1;
    endfor;
    if nShown = 0;
      sText(7: 4: '(nothing found)': AGRN);
    elseif top + nr - 1 < nShown;
      sText(rows - 2: cols - 8: 'More...': AWHT);
    else;
      sText(rows - 2: cols - 8: 'Bottom': AWHT);
    endif;
    sText(rows - 1: 2: 'F3=Exit   F5=Refresh   F12=Cancel   ' +
          'Enter on a line = go to': ABLU);
    if mymsg <> '';
      sText(rows: 2: mymsg: AWHT);
    endif;
    tgt = 0;
    for r = 1 to nr;
      if lineIdx(r) > 0;
        tgt = 6 + r;
        leave;
      endif;
    endfor;
    if tgt > 0;
      sCursor(tgt: 3);
    else;
      sCursor(3: 18);
    endif;
    sGo();
    mymsg = '';
    select;
    when aid = AF3 or aid = AF12;
      return *off;
    when aid = AHELP or aid = AF1;
      help('SEEU/OUTLINE': 'SEEU/OUTLINE');
      iter;
    when aid = APGDN;
      if top + lim <= nShown;
        top += lim;
      else;
        mymsg = 'Bottom of the list.';
      endif;
      iter;
    when aid = APGUP;
      if top > 1;
        top = %max(1: top - lim);
      else;
        mymsg = 'Top of the list.';
      endif;
      iter;
    when aid = AF5;
      flt = '';
      top = 1;
      iter;
    when aid <> AENTER;
      mymsg = 'Function key not allowed.';
      iter;
    endsl;
    // options and filter
    sel = 0;
    selK = 0;
    opt = ' ';
    for k = 1 to fN;
      if fRow(k) = 3;
        if %trim(fDta(k)) <> flt;
          flt = %trim(fDta(k));
          top = 1;
          sel = -1;
        endif;
      elseif fRow(k) >= 7 and fRow(k) - 6 <= nr and
             %trim(fDta(k)) <> '' and sel = 0;
        sel = lineIdx(fRow(k) - 6);
        selK = lineKey(fRow(k) - 6);
        opt = %trim(fDta(k));
      endif;
    endfor;
    if sel < 0;
      iter;
    endif;
    if sel = 0 and cRow >= 7 and cRow - 6 <= nr;
      sel = lineIdx(cRow - 6);
      selK = lineKey(cRow - 6);
      opt = '1';
    endif;
    if sel <= 0;
      if fu = '' and flt = '';
        mymsg = 'Type 1 or 5 next to a name, or put the cursor on it.';
      endif;
      iter;
    endif;
    if opt <> '1' and opt <> '5';
      mymsg = 'Option ' + opt + ' is not valid: type 1 or 5.';
      iter;
    endif;
    // 5 on an indicator: its references, Enter goes to one
    if opt = '5' and selK > 0 and selK <= nOL and OL(selK).grp = 12;
      sel = indRefs(%subst(OL(selK).nm: 4: 2));
      if sel = 0;
        iter;
      endif;
      opt = '1';
    endif;
    pushJump();
    tgt = sel;
    S.csrIdx = tgt;
    S.csrCol = %max(firstCol(tgt): 1);
    S.top = back(tgt: 2);
    S.csrCmd = *off;
    if opt = '5';
      findNm = '';
      for k = 1 to nOL;
        if OL(k).idx = tgt;
          findNm = OL(k).nm;
          leave;
        endif;
      endfor;
      if findNm <> '' and %scan(' ': findNm) = 0;
        FC.fstr = findNm;
        FC.occ = '1';
        // the cursor after the name, so that F16 finds the next use
        k = %scan(up(findNm): up(lnGet(tgt)));
        if k > 0;
          S.csrCol = k + %len(findNm);
        endif;
        msg = 'F16 finds the next use of ' + findNm + '.';
      endif;
    endif;
    return *on;
  enddo;
end-proc;
