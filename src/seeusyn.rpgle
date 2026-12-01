**FREE
//=====================================================================
// SEEU module SEEUSYN - syntax checking
// (bound into program SEEU; shared declarations in seeu.rpgleinc)
//=====================================================================
ctl-opt nomain option(*srcstmt:*nodebugio) bnddir('QC2LE')
        stgmdl(*teraspace) alloc(*teraspace) ccsid(*char: *jobrun);
/copy seeu.rpgleinc

//--- declarations used only in this module --------------------------
dcl-pr QMHRCVPM extpgm('QMHRCVPM');
  rcv char(4096) options(*varsize);
  len int(10) const;
  fmt char(8) const;
  stk char(10) const;
  stkctr int(10) const;
  mtype char(10) const;
  key char(4) const;
  wait int(10) const;
  action char(10) const;
  err likeds(ErrX_t);
end-pr;

//--- keyword lists for the RPG checkers ------------------------------
dcl-c R4OPS1 ' ACQ ADD ADDDUR ALLOC AND ANDEQ ANDNE ANDGT ANDLT ANDGE +
ANDLE BEGSR BITOFF BITON CAB CABEQ CABNE CABGT CABLT CABGE CABLE CALL +
CALLB CALLP CAS CASEQ CASNE CASGT CASLT CASGE CASLE CAT CHAIN CHECK +
CHECKR CLEAR CLOSE COMMIT COMP DATA-GEN DATA-INTO DEALLOC DEFINE +
DELETE DIV DO DOU DOUEQ DOUNE DOUGT DOULT DOUGE DOULE DOW DOWEQ DOWNE +
DOWGT DOWLT DOWGE DOWLE DSPLY DUMP ELSE ELSEIF END ENDCS ENDDO ENDFOR +
ENDIF ENDMON ENDSL ENDSR EVAL EVALR EVAL-CORR EXCEPT EXFMT EXSR +
EXTRCT FEOD FOR FOR-EACH FORCE GOTO IF IFEQ IFNE IFGT IFLT IFGE IFLE ';
dcl-c R4OPS2 ' IN ITER KFLD KLIST LEAVE LEAVESR LOOKUP MHHZO MHLZO +
MLHZO MLLZO MONITOR MOVE MOVEA MOVEL MULT MVR NEXT OCCUR ON-ERROR +
ON-EXCP ON-EXIT OPEN OR OREQ ORNE ORGT ORLT ORGE ORLE OTHER OUT PARM +
PLIST POST READ READC READE READP READPE REALLOC REL RESET RETURN +
ROLBK SCAN SELECT SETGT SETLL SETOFF SETON SHTDN SND-MSG SORTA SQRT +
SUB SUBDUR SUBST TAG TEST TESTB TESTN TESTZ TIME UNLOCK UPDATE WHEN +
WHEN-IN WHEN-IS WHENEQ WHENNE WHENGT WHENLT WHENGE WHENLE WRITE +
XFOOT XLATE XML-INTO XML-SAX Z-ADD Z-SUB ';
dcl-c R4EXT ' EVAL EVALR EVAL-CORR IF ELSEIF DOW DOU WHEN WHEN-IN +
WHEN-IS FOR FOR-EACH CALLP RETURN ON-ERROR ON-EXCP SORTA XML-INTO +
XML-SAX DATA-INTO DATA-GEN DEALLOC SND-MSG ';
dcl-c R4NOOPER ' ELSE ENDDO ENDFOR ENDIF ENDMON ENDSL OTHER MONITOR +
LEAVE ITER LEAVESR ON-EXIT ';
dcl-c R4NEEDOP ' IF ELSEIF DOW DOU WHEN FOR FOR-EACH EXSR BEGSR CHAIN +
READE SETLL SETGT DCL-S DCL-C DCL-DS DCL-PR DCL-PI DCL-PROC DCL-F +
EVAL EVALR CALLP WHEN-IN WHEN-IS ';
dcl-c R4STRONG ' IF ELSE ELSEIF ENDIF DOW DOU ENDDO FOR FOR-EACH +
ENDFOR SELECT WHEN WHEN-IN WHEN-IS OTHER ENDSL MONITOR ON-ERROR +
ON-EXCP ON-EXIT ENDMON BEGSR ENDSR CTL-OPT DCL-F DCL-S DCL-C DCL-DS +
DCL-PR DCL-PI DCL-PROC DCL-ENUM END-DS END-PR END-PI END-PROC +
END-ENUM RETURN EXSR LEAVE ITER LEAVESR EXEC ';
dcl-c R4DIR ' COPY INCLUDE IF ELSEIF ELSE ENDIF DEFINE UNDEFINE EOF +
TITLE EJECT SPACE FREE END-FREE SET RESTORE CHARCOUNT ';
dcl-c R3OPS1 ' ACQ ADD ANDEQ ANDNE ANDGT ANDLT ANDGE ANDLE BEGSR BITOF +
BITON CAB CABEQ CABNE CABGT CABLT CABGE CABLE CALL CAS CASEQ CASNE +
CASGT CASLT CASGE CASLE CAT CHAIN CHECK CHEKR CLEAR CLOSE COMIT COMP +
DEBUG DEFN DELET DIV DO DOUEQ DOUNE DOUGT DOULT DOUGE DOULE DOWEQ +
DOWNE DOWGT DOWLT DOWGE DOWLE DSPLY DUMP ELSE END ENDCS ENDDO ENDIF +
ENDSL ENDSR EXCPT EXFMT EXSR EXTRC FEOD FORCE FREE GOTO IFEQ IFNE ';
dcl-c R3OPS2 ' IFGT IFLT IFGE IFLE IN ITER KFLD KLIST LEAVE LOKUP +
MHHZO MHLZO MLHZO MLLZO MOVE MOVEA MOVEL MULT MVR NEXT OCUR OPEN OREQ +
ORNE ORGT ORLT ORGE ORLE OTHER OUT PARM PLIST POST READ READC READE +
READP REDPE REL RESET RETRN ROLBK SCAN SELEC SETGT SETLL SETOF SETON +
SHTDN SORTA SQRT SUB SUBST TAG TESTB TESTN TESTZ TIME UNLCK UPDAT +
WHEQ WHNE WHGT WHLT WHGE WHLE WRITE XFOOT XLATE Z-ADD Z-SUB ';
dcl-c INDLIST ' H1 H2 H3 H4 H5 H6 H7 H8 H9 L0 L1 L2 L3 L4 L5 L6 L7 L8 +
L9 LR MR RT OA OB OC OD OE OF OG OV U1 U2 U3 U4 U5 U6 U7 U8 KA KB KC KD +
KE KF KG KH KI KJ KK KL KM KN KP KQ KR KS KT KU KV KW KX KY 1P ';

//=====================================================================
// syntax checking
//=====================================================================
dcl-proc inList export;
  dcl-pi *n ind;
    lst varchar(2000) const;
    w varchar(64) const;
  end-pi;
  if %len(w) = 0;
    return *off;
  endif;
  return %scan(' ' + w + ' ': lst) > 0;
end-proc;

dcl-proc isFF export;
  dcl-pi *n ind;
  end-pi;
  if S.lang <> 'R4' or nL = 0;
    return *off;
  endif;
  return up(sub(lnGet(1): 1: 6)) = '**FREE';
end-proc;

// first record of compile-time data (nL + 1 when there is none)
dcl-proc ctdStart export;
  dcl-pi *n int(10);
    ff ind const;
  end-pi;
  dcl-s j int(10);
  dcl-s t varchar(12);
  for j = 1 to nL;
    if LN(j).kind <> ' ' or LN(j).len < 2;
      iter;
    endif;
    pTB = LN(j).txt;
    if %subst(TB: 1: 2) <> '**';
      iter;
    endif;
    if j = 1 and ff;
      iter;
    endif;
    t = up(sub(lnGet(j): 1: 8));
    if %subst(t: 1: 8) = '**CTDATA' or %subst(t: 1: 8) = '**FTRANS' or
       %subst(t: 1: 8) = '**ALTSEQ';
      return j;
    endif;
    if not ff and %subst(t: 3: 1) = ' ';
      return j;
    endif;
  endfor;
  return nL + 1;
end-proc;

// kind of an RPG IV record: B blank, C comment, D directive,
// F free-form code, X fixed specification, E bad position 6/7
dcl-proc r4Kind export;
  dcl-pi *n char(1);
    i int(10) const;
    ff ind const;
    code varchar(4096);
  end-pi;
  dcl-s t varchar(4096);
  dcl-s tt varchar(4096);
  dcl-s c6 char(1);
  dcl-s c7 char(1);
  t = lnGet(i);
  code = '';
  if %len(%trim(t)) = 0;
    return 'B';
  endif;
  if ff;
    tt = %trim(t);
    if %len(tt) >= 2 and %subst(tt: 1: 2) = '//';
      return 'C';
    endif;
    if %subst(tt: 1: 1) = '/';
      code = tt;
      return 'D';
    endif;
    code = t;
    return 'F';
  endif;
  c6 = sub(t: 6: 1);
  c7 = sub(t: 7: 1);
  if c7 = '*';
    return 'C';
  endif;
  if c6 = ' ' and c7 = '/';
    code = sub(t: 7: 74);
    return 'D';
  endif;
  if c6 = ' ' and c7 = ' ';
    code = sub(t: 8: 73);
    tt = %trim(code);
    if %len(tt) = 0;
      return 'B';
    endif;
    if %len(tt) >= 2 and %subst(tt: 1: 2) = '//';
      return 'C';
    endif;
    return 'F';
  endif;
  if c6 = ' ';
    return 'E';
  endif;
  return 'X';
end-proc;

// does the free-form code of a line end a statement (; outside text)
dcl-proc endsStmt export;
  dcl-pi *n ind;
    code varchar(4096) const;
  end-pi;
  dcl-s p int(10);
  dcl-s c char(1);
  dcl-s inLit ind;
  dcl-s last char(1);
  last = ' ';
  for p = 1 to %len(code);
    c = %subst(code: p: 1);
    if inLit;
      if c = QUOTE;
        inLit = *off;
      endif;
      iter;
    endif;
    if c = QUOTE;
      inLit = *on;
      last = c;
      iter;
    endif;
    if c = '/' and p < %len(code) and %subst(code: p + 1: 1) = '/';
      leave;
    endif;
    if c <> ' ';
      last = c;
    endif;
  endfor;
  return last = ';';
end-proc;

dcl-proc firstWord export;
  dcl-pi *n varchar(64);
    s varchar(4096) const;
  end-pi;
  dcl-s t varchar(4096);
  dcl-s p int(10);
  t = up(%trim(s));
  if %len(t) = 0;
    return '';
  endif;
  p = %check(UPPERS + DIGITS + NAMEX + '-': t);
  if p = 0;
    p = %len(t) + 1;
  endif;
  if p = 1;
    return '';
  endif;
  return %subst(t: 1: %min(p - 1: 64));
end-proc;

dcl-proc isIndic;
  dcl-pi *n ind;
    x char(2) const;
  end-pi;
  dcl-s u char(2);
  u = up(x);
  if u = '  ';
    return *on;
  endif;
  if %check(DIGITS: u) = 0;
    return u <> '00';
  endif;
  return inList(INDLIST: u);
end-proc;

dcl-proc numOrBlank;
  dcl-pi *n ind;
    s varchar(20) const;
    sign ind const options(*nopass);
  end-pi;
  dcl-s t varchar(20);
  t = %trim(s);
  if %len(t) = 0;
    return *on;
  endif;
  if %parms >= 2 and sign;
    if %subst(t: 1: 1) = '+' or %subst(t: 1: 1) = '-';
      if %len(t) = 1;
        return *off;
      endif;
      t = %subst(t: 2);
    endif;
  endif;
  return %check(DIGITS: t) = 0;
end-proc;

dcl-proc extOk;
  dcl-pi *n ind;
    e varchar(20) const;
  end-pi;
  return %check('ADEHMNPRTZ ': up(e)) = 0;
end-proc;

dcl-proc r4Directive;
  dcl-pi *n varchar(132);
    code varchar(4096) const;
    ff ind const;
  end-pi;
  dcl-s t varchar(4096);
  dcl-s w varchar(64);
  t = %trim(code);
  if %len(t) < 2;
    return 'Compiler directive name is missing after the slash.';
  endif;
  w = firstWord(%subst(t: 2));
  if w = 'EXEC';
    return '';
  endif;
  if not inList(R4DIR: w);
    return 'Compiler directive /' + w + ' is not valid.';
  endif;
  if ff and (w = 'FREE' or w = 'END-FREE');
    return '/' + w + ' is not allowed in **FREE source.';
  endif;
  if (w = 'COPY' or w = 'INCLUDE') and %len(%trim(%subst(t: 2 + %len(w))))
     = 0;
    return 'The member to copy is missing after /' + w + '.';
  endif;
  return '';
end-proc;

// fixed-form RPG IV specification
dcl-proc r4Fixed;
  dcl-pi *n varchar(132);
    t varchar(4096) const;
  end-pi;
  dcl-s L char(100);
  dcl-s sp char(1);
  dcl-s op varchar(20);
  dcl-s base varchar(20);
  dcl-s ext varchar(20);
  dcl-s p int(10);
  dcl-s q int(10);
  dcl-s dev varchar(10);
  dcl-s dt char(2);
  dcl-s lv char(2);
  L = sub(t: 1: 100);
  sp = up(%subst(L: 6: 1));
  select;
  when sp = 'H';
    return '';
  when sp = 'F';
    if %subst(L: 7: 10) = ' ';
      return '';
    endif;
    if %scan(up(%subst(L: 17: 1)): 'IOUC') = 0 or %subst(L: 17: 1) = ' ';
      return 'File type in position 17 must be I, O, U or C.';
    endif;
    if %scan(up(%subst(L: 18: 1)): ' PSRTF') = 0;
      return 'File designation in position 18 must be blank, P, S, R, T ' +
             'or F.';
    endif;
    if %scan(up(%subst(L: 19: 1)): ' E') = 0;
      return 'End of file in position 19 must be blank or E.';
    endif;
    if %scan(up(%subst(L: 20: 1)): ' A') = 0;
      return 'File addition in position 20 must be blank or A.';
    endif;
    if %scan(up(%subst(L: 21: 1)): ' AD') = 0;
      return 'Sequence in position 21 must be blank, A or D.';
    endif;
    if %scan(up(%subst(L: 22: 1)): 'FE') = 0 or %subst(L: 22: 1) = ' ';
      return 'File format in position 22 must be F or E.';
    endif;
    if not numOrBlank(%subst(L: 23: 5));
      return 'Record length in positions 23-27 must be numeric.';
    endif;
    dev = up(%trim(%subst(L: 36: 7)));
    if dev <> 'DISK' and dev <> 'PRINTER' and dev <> 'WORKSTN' and
       dev <> 'SPECIAL' and dev <> 'SEQ';
      return 'Device in positions 36-42 must be DISK, PRINTER, WORKSTN, ' +
             'SPECIAL or SEQ.';
    endif;
    return '';
  when sp = 'D';
    dt = up(%subst(L: 24: 2));
    if dt <> '  ' and dt <> 'C ' and dt <> 'DS' and dt <> 'PI' and
       dt <> 'PR' and dt <> 'S ';
      return 'Definition type in positions 24-25 must be blank, C, DS, ' +
             'PI, PR or S.';
    endif;
    if %scan(up(%subst(L: 22: 1)): ' E') = 0;
      return 'External description in position 22 must be blank or E.';
    endif;
    if %scan(up(%subst(L: 23: 1)): ' SU') = 0;
      return 'Data structure type in position 23 must be blank, S or U.';
    endif;
    if not numOrBlank(%subst(L: 26: 7));
      return 'From position in positions 26-32 must be numeric.';
    endif;
    if not numOrBlank(%subst(L: 33: 7): *on);
      return 'To position / length in positions 33-39 must be numeric.';
    endif;
    if %scan(up(%subst(L: 40: 1)): ' ABCDFGINOPSTUZ*') = 0;
      return 'Internal data type in position 40 is not valid.';
    endif;
    if not numOrBlank(%subst(L: 41: 2));
      return 'Decimal positions in positions 41-42 must be numeric.';
    endif;
    return '';
  when sp = 'I';
    return '';
  when sp = 'C';
    if %subst(L: 7: 1) = '/' or %subst(L: 7: 1) = '+';
      return '';
    endif;
    lv = up(%subst(L: 7: 2));
    if lv <> '  ' and lv <> 'LR' and lv <> 'SR' and lv <> 'AN' and
       lv <> 'OR' and not (%subst(lv: 1: 1) = 'L' and
       %check(DIGITS: %subst(lv: 2: 1)) = 0);
      return 'Control level in positions 7-8 is not valid.';
    endif;
    if %scan(up(%subst(L: 9: 1)): ' N') = 0;
      return 'Position 9 must be blank or N.';
    endif;
    if not isIndic(%subst(L: 10: 2));
      return 'Conditioning indicator in positions 10-11 is not valid.';
    endif;
    op = up(%trim(%subst(L: 26: 10)));
    if op = '';
      if %subst(L: 12: 14) <> ' ' or %subst(L: 50: 27) <> ' ';
        if %subst(L: 36: 14) = ' ';
          return 'Operation code in positions 26-35 is missing.';
        endif;
      endif;
      return '';
    endif;
    p = %scan('(': op);
    if p > 0;
      base = %trim(%subst(op: 1: p - 1));
      q = %scan(')': op: p);
      if q = 0;
        return 'Operation extender is not closed by a parenthesis.';
      endif;
      if q > p + 1;
        ext = %subst(op: p + 1: q - p - 1);
      else;
        ext = '';
      endif;
      if not extOk(ext);
        return 'Operation extender ' + ext + ' is not valid.';
      endif;
    else;
      base = op;
    endif;
    if not inList(R4OPS1: base) and not inList(R4OPS2: base);
      return 'Operation code ' + base + ' is not valid.';
    endif;
    if inList(R4EXT: base);
      return '';
    endif;
    if not numOrBlank(%subst(L: 64: 5));
      return 'Field length in positions 64-68 must be numeric.';
    endif;
    if not numOrBlank(%subst(L: 69: 2));
      return 'Decimal positions in positions 69-70 must be numeric.';
    endif;
    if not isIndic(%subst(L: 71: 2)) or not isIndic(%subst(L: 73: 2)) or
       not isIndic(%subst(L: 75: 2));
      return 'Resulting indicator in positions 71-76 is not valid.';
    endif;
    return '';
  when sp = 'O';
    if %subst(L: 7: 10) <> ' ' and %scan(up(%subst(L: 17: 1)): ' HDTE') = 0;
      return 'Type in position 17 must be H, D, T or E.';
    endif;
    return '';
  when sp = 'P';
    if %scan(up(%subst(L: 24: 1)): ' BE') = 0;
      return 'Position 24 must be B (begin) or E (end).';
    endif;
    return '';
  endsl;
  return 'Specification type ' + sp + ' in position 6 is not valid.';
end-proc;

// check one free-form statement starting at record s
// *on when an expression ends with an operator ("if a = ;", "x = (b +)")
// the text is in capitals, with every literal replaced by one '"'
dcl-proc exprCut;
  dcl-pi *n ind;
    b varchar(8000) const;
  end-pi;
  dcl-s t varchar(8000);
  dcl-s l int(10);
  dcl-s c char(1);
  dcl-s k int(10);
  dcl-s w varchar(8);
  t = %trimr(b);
  if %len(t) = 0;
    return *off;
  endif;
  // the end of the statement and every place before a ')'
  for k = 0 to %len(t);
    if k > 0;
      if %subst(t: k: 1) <> ')';
        iter;
      endif;
      l = k - 1;
    else;
      l = %len(t);
    endif;
    dow l > 0 and %subst(t: l: 1) = ' ';
      l -= 1;
    enddo;
    if l < 1;
      iter;
    endif;
    c = %subst(t: l: 1);
    if c = '=' or c = '+' or c = '-' or c = '/' or c = '<' or c = '>';
      return *on;
    endif;
    // '*' alone is an operator; *ON, *ALL... end with a letter
    if c = '*' and (l = 1 or %subst(t: l - 1: 1) = ' ' or
                    %subst(t: l - 1: 1) = '*');
      if l = 1 or %subst(t: l - 1: 1) <> '(';
        return *on;
      endif;
    endif;
    if l >= 4;
      w = %subst(t: l - 3: 4);
      if w = ' AND' or w = '(AND';
        return *on;
      endif;
    endif;
    if l >= 3;
      w = %subst(t: l - 2: 3);
      if w = ' OR' or w = '(OR';
        return *on;
      endif;
    endif;
  endfor;
  return *off;
end-proc;

dcl-proc r4Stmt;
  dcl-pi *n;
    s int(10) const;
    ff ind const;
    ctd int(10) const;
    eLine int(10);
    err varchar(132);
    errLine int(10);
  end-pi;
  dcl-s buf varchar(8000);
  dcl-s code varchar(4096);
  dcl-s k int(10);
  dcl-s p int(10);
  dcl-s c char(1);
  dcl-s nx char(1);
  dcl-s depth int(10);
  dcl-s inLit ind;
  dcl-s ended ind;
  dcl-s lastCode int(10);
  dcl-s knd char(1);
  dcl-s w varchar(64);
  dcl-s b varchar(8000);
  dcl-s rest varchar(8000);
  dcl-s tok varchar(64);
  dcl-s q int(10);
  dcl-s d2 int(10);
  dcl-s litLast char(1);
  dcl-s lim int(10);
  err = '';
  errLine = s;
  eLine = s;
  buf = '';
  depth = 0;
  inLit = *off;
  ended = *off;
  lastCode = s;
  lim = s + 400;
  if lim > nL;
    lim = nL;
  endif;
  k = s;
  dow k <= lim and k < ctd and not ended;
    if LN(k).kind = 'F';
      k += 1;
      iter;
    endif;
    knd = r4Kind(k: ff: code);
    if knd = 'C' or knd = 'B';
      k += 1;
      iter;
    endif;
    if knd <> 'F';
      leave;
    endif;
    if not inLit and %len(%trim(buf)) > 0;
      w = firstWord(code);
      if inList(R4STRONG: w);
        leave;
      endif;
    endif;
    p = 1;
    dow p <= %len(code);
      c = %subst(code: p: 1);
      if p < %len(code);
        nx = %subst(code: p + 1: 1);
      else;
        nx = ' ';
      endif;
      if inLit;
        if c = QUOTE;
          if nx = QUOTE;
            p += 2;
            iter;
          endif;
          inLit = *off;
        elseif c <> ' ';
          litLast = c;
        endif;
        p += 1;
        iter;
      endif;
      if c = QUOTE;
        inLit = *on;
        litLast = ' ';
        buf += '"';
        p += 1;
        iter;
      endif;
      if c = '/' and nx = '/';
        leave;
      endif;
      if c = '(';
        depth += 1;
      elseif c = ')';
        depth -= 1;
        if depth < 0 and err = '';
          err = 'A right parenthesis has no matching left parenthesis.';
          errLine = k;
        endif;
      elseif c = ';';
        buf += ';';
        ended = *on;
        leave;
      endif;
      buf += %xlate(LOWERS: UPPERS: c);
      p += 1;
    enddo;
    if inLit and not ended;
      if litLast = '+' or litLast = '-';
        // literal continued on the next record
      else;
        if err = '';
          err = 'Character literal is not ended by an apostrophe.';
          errLine = k;
        endif;
        inLit = *off;
      endif;
    endif;
    lastCode = k;
    buf += ' ';
    k += 1;
  enddo;
  eLine = lastCode;
  if not ended;
    if err = '';
      err = 'Semicolon is missing at the end of the statement.';
      errLine = lastCode;
    endif;
    return;
  endif;
  if err <> '';
    return;
  endif;
  if depth <> 0;
    err = 'Parentheses are not balanced in the statement.';
    errLine = lastCode;
    return;
  endif;
  // the operation
  b = %trim(buf);
  if %len(b) > 0 and %subst(b: %len(b): 1) = ';';
    b = %trim(%subst(b: 1: %len(b) - 1));
  endif;
  if %len(b) = 0;
    return;
  endif;
  // an operator just before the semicolon or a closing parenthesis
  if firstWord(b) <> 'EXEC' and exprCut(b);
    err = 'The expression is not complete.';
    errLine = lastCode;
    return;
  endif;
  tok = firstWord(b);
  if tok = '';
    return;
  endif;
  if %len(b) > %len(tok);
    rest = %trim(%subst(b: %len(tok) + 1));
  else;
    rest = '';
  endif;
  if inList(R4FREE1: tok) or inList(R4FREE2: tok);
    if tok = 'EXEC';
      if %len(rest) < 3 or %subst(rest: 1: 3) <> 'SQL';
        err = 'EXEC must be followed by SQL.';
        errLine = s;
      endif;
      return;
    endif;
    // operation extender
    if %len(rest) > 0 and %subst(rest: 1: 1) = '(';
      q = %scan(')': rest);
      if q > 2 and q <= 8 and %check(UPPERS + ' ': %subst(rest: 2: q - 2)) = 0;
        if not extOk(%subst(rest: 2: q - 2));
          err = 'Operation extender ' + %trim(%subst(rest: 2: q - 2)) +
                ' is not valid for ' + tok + '.';
          errLine = s;
          return;
        endif;
        if q < %len(rest);
          rest = %trim(%subst(rest: q + 1));
        else;
          rest = '';
        endif;
      endif;
    endif;
    if inList(R4NOOPER: tok) and %len(rest) > 0;
      err = 'Operation ' + tok + ' does not allow operands.';
      errLine = s;
      return;
    endif;
    if inList(R4NEEDOP: tok) and %len(rest) = 0;
      err = 'An operand is missing for operation ' + tok + '.';
      errLine = s;
      return;
    endif;
    if (tok = 'EVAL' or tok = 'EVALR') and %scan('=': rest) = 0;
      err = 'The assignment of ' + tok + ' has no equal sign.';
      errLine = s;
    endif;
    return;
  endif;
  // a subfield or a parameter between DCL-DS / DCL-PR / DCL-PI and
  // their END-xx: a name and its definition, not an operation
  if bsOk and inDecl(s);
    return;
  endif;
  // assignment or procedure call
  if %len(b) > %len(tok);
    rest = %subst(b: %len(tok) + 1);
  else;
    rest = '';
  endif;
  dow %len(rest) > 0;
    if %subst(rest: 1: 1) = '(';
      d2 = 0;
      for q = 1 to %len(rest);
        if %subst(rest: q: 1) = '(';
          d2 += 1;
        elseif %subst(rest: q: 1) = ')';
          d2 -= 1;
          if d2 = 0;
            leave;
          endif;
        endif;
      endfor;
      if q >= %len(rest);
        rest = '';
      else;
        rest = %subst(rest: q + 1);
      endif;
    elseif %subst(rest: 1: 1) = '.';
      w = firstWord(%subst(rest: 2));
      if %len(w) = 0;
        leave;
      endif;
      if 1 + %len(w) >= %len(rest);
        rest = '';
      else;
        rest = %subst(rest: 2 + %len(w));
      endif;
    else;
      leave;
    endif;
  enddo;
  rest = %trim(rest);
  if %len(rest) = 0;
    return;
  endif;
  c = %subst(rest: 1: 1);
  if c = '=' or c = '+' or c = '-' or c = '*' or c = '/';
    return;
  endif;
  err = 'Operation code ' + tok + ' is not valid.';
  errLine = s;
end-proc;

dcl-proc chkR4;
  dcl-pi *n;
    i int(10) const;
  end-pi;
  dcl-s ff ind;
  dcl-s ctd int(10);
  dcl-s knd char(1);
  dcl-s code varchar(4096);
  dcl-s c2 varchar(4096);
  dcl-s s int(10);
  dcl-s k int(10);
  dcl-s e int(10);
  dcl-s el int(10);
  dcl-s err varchar(132);
  dcl-s kk char(1);
  ff = isFF();
  ctd = ctdStart(ff);
  if i >= ctd or (i = 1 and ff);
    lnSetMsg(i: '');
    return;
  endif;
  knd = r4Kind(i: ff: code);
  select;
  when knd = 'B' or knd = 'C';
    lnSetMsg(i: '');
  when knd = 'D';
    lnSetMsg(i: r4Directive(code: ff));
  when knd = 'X';
    lnSetMsg(i: r4Fixed(lnGet(i)));
  when knd = 'E';
    lnSetMsg(i: 'Position 6 has no specification type; positions 6 and 7 ' +
             'must be blank for free-form code.');
  when knd = 'F';
    s = i;
    for k = i - 1 downto 1;
      if LN(k).kind = 'F';
        iter;
      endif;
      if k = 1 and ff;
        s = 2;
        leave;
      endif;
      kk = r4Kind(k: ff: c2);
      if kk = 'C' or kk = 'B';
        if k = 1;
          s = 1;
        endif;
        iter;
      endif;
      if kk <> 'F' or endsStmt(c2);
        s = k + 1;
        leave;
      endif;
      s = k;
      if i - k > 400;
        leave;
      endif;
    endfor;
    r4Stmt(s: ff: ctd: e: err: el);
    if e < i;
      e = i;
    endif;
    for k = s to e;
      if k >= 1 and k <= nL;
        lnSetMsg(k: '');
      endif;
    endfor;
    if err <> '';
      if el < 1 or el > nL;
        el = i;
      endif;
      lnSetMsg(el: err);
    endif;
  endsl;
end-proc;

// RPG III (RPG/400) specifications
dcl-proc chkR3;
  dcl-pi *n;
    i int(10) const;
  end-pi;
  dcl-s t varchar(4096);
  dcl-s L char(80);
  dcl-s sp char(1);
  dcl-s op varchar(10);
  dcl-s lv char(2);
  dcl-s e varchar(132);
  dcl-s k int(10);
  t = lnGet(i);
  e = '';
  if i >= ctdStart(*off) or %len(%trim(t)) = 0;
    lnSetMsg(i: '');
    return;
  endif;
  L = sub(t: 1: 80);
  sp = up(%subst(L: 6: 1));
  if %subst(L: 7: 1) = '*';
    lnSetMsg(i: '');
    return;
  endif;
  if %subst(L: 7: 1) = '/' and sp = ' ';
    if not inList(' COPY EJECT SPACE TITLE INCLUDE ':
                  firstWord(%subst(L: 8: 20)));
      e = 'Compiler directive in position 7 is not valid.';
    endif;
    lnSetMsg(i: e);
    return;
  endif;
  if %scan(sp: 'HFELICOU') = 0 or sp = ' ';
    lnSetMsg(i: 'Specification type ' + sp + ' in position 6 is not valid.');
    return;
  endif;
  if sp = 'C';
    if %subst(L: 7: 1) = '/' or %subst(L: 7: 1) = '+';
      lnSetMsg(i: '');
      return;
    endif;
    lv = up(%subst(L: 7: 2));
    if lv <> '  ' and lv <> 'LR' and lv <> 'SR' and lv <> 'AN' and
       lv <> 'OR' and not (%subst(lv: 1: 1) = 'L' and
       %check(DIGITS: %subst(lv: 2: 1)) = 0);
      e = 'Control level in positions 7-8 is not valid.';
    endif;
    for k = 9 by 3 to 15;
      if e = '' and (%scan(up(%subst(L: k: 1)): ' N') = 0 or
         not isIndic(%subst(L: k + 1: 2)));
        e = 'Conditioning indicator in positions ' + n2s(k) + '-' +
            n2s(k + 2) + ' is not valid.';
      endif;
    endfor;
    op = up(%trim(%subst(L: 28: 5)));
    if e = '' and op = '' and (%subst(L: 18: 10) <> ' ' or
       %subst(L: 33: 27) <> ' ');
      e = 'Operation code in positions 28-32 is missing.';
    endif;
    if e = '' and op <> '' and not inList(R3OPS1: op) and
       not inList(R3OPS2: op);
      e = 'Operation code ' + op + ' is not valid.';
    endif;
    if e = '' and not numOrBlank(%subst(L: 49: 3));
      e = 'Field length in positions 49-51 must be numeric.';
    endif;
    if e = '' and not numOrBlank(%subst(L: 52: 1));
      e = 'Decimal positions in position 52 must be numeric.';
    endif;
    if e = '' and %scan(up(%subst(L: 53: 1)): ' H') = 0;
      e = 'Half adjust in position 53 must be blank or H.';
    endif;
    if e = '' and (not isIndic(%subst(L: 54: 2)) or
       not isIndic(%subst(L: 56: 2)) or not isIndic(%subst(L: 58: 2)));
      e = 'Resulting indicator in positions 54-59 is not valid.';
    endif;
  endif;
  lnSetMsg(i: e);
end-proc;

//--- CL, command definition and binder source through QCAPCMD --------
dcl-proc clStrip export;
  dcl-pi *n varchar(4096);
    t varchar(4096) const;
  end-pi;
  dcl-s r varchar(4096);
  dcl-s p int(10);
  dcl-s c char(1);
  dcl-s inLit ind;
  dcl-s inCmt ind;
  r = '';
  p = 1;
  dow p <= %len(t);
    c = %subst(t: p: 1);
    if inCmt;
      if c = '*' and p < %len(t) and %subst(t: p + 1: 1) = '/';
        inCmt = *off;
        p += 2;
        r += ' ';
        iter;
      endif;
      p += 1;
      iter;
    endif;
    if inLit;
      if c = QUOTE;
        inLit = *off;
      endif;
      r += c;
      p += 1;
      iter;
    endif;
    if c = QUOTE;
      inLit = *on;
    elseif c = '/' and p < %len(t) and %subst(t: p + 1: 1) = '*';
      inCmt = *on;
      p += 2;
      iter;
    endif;
    r += c;
    p += 1;
  enddo;
  return %trimr(r);
end-proc;

dcl-proc clCont export;
  dcl-pi *n ind;
    t varchar(4096) const;
  end-pi;
  dcl-s r varchar(4096);
  r = clStrip(t);
  if %len(r) = 0;
    return *off;
  endif;
  return %subst(r: %len(r): 1) = '+' or %subst(r: %len(r): 1) = '-';
end-proc;

dcl-proc chkCL;
  dcl-pi *n;
    i int(10) const;
  end-pi;
  dcl-ds op qualified;
    typ int(10) pos(1);
    dbcs char(1) pos(5);
    prmpt char(1) pos(6);
    syn char(1) pos(7);
    key char(4) pos(8);
    ccsid int(10) pos(12);
    rsv char(5) pos(16);
  end-ds;
  dcl-ds rm qualified;
    bret int(10);
    bavl int(10);
    sev int(10);
    msgid char(7);
    mtype char(2);
    key char(4);
    rsv char(7);
    ccst int(10);
    ccret int(10);
    lret int(10);
    lavl int(10);
    dta char(1000);
  end-ds;
  dcl-s sl int(10);
  dcl-s e int(10);
  dcl-s j int(10);
  dcl-s st varchar(6000);
  dcl-s pc varchar(4096);
  dcl-s chg char(6000);
  dcl-s lab varchar(64);
  dcl-s f varchar(6000);
  dcl-s chgl int(10);
  dcl-s m varchar(240);
  dcl-s p int(10);
  dcl-s w varchar(64);
  dcl-s cont char(1);
  sl = i;
  dow sl > 1 and LN(sl - 1).kind = ' ' and clCont(lnGet(sl - 1));
    sl -= 1;
  enddo;
  e = i;
  dow e < nL and LN(e).kind = ' ' and clCont(lnGet(e));
    e += 1;
  enddo;
  st = '';
  cont = ' ';
  for j = sl to e;
    pc = clStrip(lnGet(j));
    if cont = '+';
      pc = %triml(pc);
    endif;
    cont = ' ';
    if %len(pc) > 0 and (%subst(pc: %len(pc): 1) = '+' or
       %subst(pc: %len(pc): 1) = '-');
      cont = %subst(pc: %len(pc): 1);
      pc = %subst(pc: 1: %len(pc) - 1);
    endif;
    if %len(st) + %len(pc) < 6000;
      st += pc;
    endif;
  endfor;
  st = %trim(st);
  // a label in front of the command
  w = firstWord(st);
  lab = '';
  if %len(w) > 0 and %len(st) > %len(w) and
     %subst(st: %len(w) + 1: 1) = ':';
    lab = w;
    if %len(st) > %len(w) + 1;
      st = %trim(%subst(st: %len(w) + 2));
    else;
      st = '';
    endif;
  endif;
  for j = sl to e;
    lnSetMsg(j: '');
  endfor;
  if %len(st) = 0;
    return;
  endif;
  op = *allx'00';
  select;
  when S.lang = 'CLP';
    op.typ = 4;
  when S.lang = 'CMD';
    op.typ = 6;
  when S.lang = 'BND';
    op.typ = 7;
  other;
    op.typ = 9;
  endsl;
  op.dbcs = '0';
  op.prmpt = '0';
  op.syn = '0';
  op.ccsid = 0;
  ErrX.prov = 256;
  ErrX.avail = 0;
  monitor;
    chgl = 0;
    QCAPCMD(st: %len(st): op: 20: 'CPOP0100': chg: %size(chg): chgl: ErrX);
  on-error;
    ErrX.avail = 1;
    ErrX.msgid = PSDS.excId;
  endmon;
  if ErrX.avail = 0;
    // like SEU, a correct statement on one record is written back in the
    // standard CL layout: label in 1, command in 14, parameters in 25
    if D.clFmt and sl = e and (op.typ = 4 or op.typ = 9) and
       chgl > 0 and chgl <= %size(chg) and
       %scan('/*': lnGet(i)) = 0;
      f = %trim(%subst(chg: 1: chgl));
      p = %scan(' ': f);
      if p = 0 and %len(f) <= 64;
        w = f;
      elseif p = 0 or p > 65;
        w = '';
      else;
        w = %subst(f: 1: p - 1);
      endif;
      if %len(w) > 0;
        if %len(f) > %len(w);
          f = padR(w: 10) + ' ' + %trim(%subst(f: %len(w) + 1));
        endif;
        if lab <> '';
          if %len(lab) <= 11;
            f = padR(lab + ':': 13) + f;
          else;
            f = lab + ': ' + f;
          endif;
        else;
          f = '             ' + f;
        endif;
        if %len(%trimr(f)) <= %min(recWidth(): 80) and
           %trimr(f) <> %trimr(lnGet(i));
          lnSet(i: %trimr(f));
        endif;
      endif;
    endif;
    return;
  endif;
  // the diagnostic messages of the command analyzer
  m = '';
  for p = 1 to 20;
    clear rm;
    ErrX.prov = 256;
    monitor;
      QMHRCVPM(rm: %size(rm): 'RCVM0100': '*': 0: '*DIAG': ' ': 0:
               '*REMOVE': ErrX);
    on-error;
      leave;
    endmon;
    if rm.msgid = ' ';
      leave;
    endif;
    if m = '';
      if rm.lret > 0;
        m = msgText(rm.msgid: %subst(rm.dta: 1: %min(rm.lret: 512)));
      else;
        m = msgText(rm.msgid: '');
      endif;
    endif;
  endfor;
  if m = '';
    m = 'Statement is not valid: ' + msgText(ErrX.msgid: '');
  endif;
  lnSetMsg(i: m);
end-proc;

// check one record according to the language of the session
dcl-proc chkLine export;
  dcl-pi *n;
    i int(10) const;
  end-pi;
  if i < 1 or i > nL or LN(i).kind <> ' ';
    return;
  endif;
  select;
  when S.lang = 'R4';
    chkR4(i);
  when S.lang = 'R3';
    chkR3(i);
  when S.lang = 'CLP' or S.lang = 'CLE' or S.lang = 'CMD' or
       S.lang = 'BND';
    chkCL(i);
  other;
    lnSetMsg(i: '');
  endsl;
end-proc;

dcl-proc canCheck export;
  dcl-pi *n ind;
  end-pi;
  return S.lang = 'R4' or S.lang = 'R3' or S.lang = 'CLP' or
         S.lang = 'CLE' or S.lang = 'CMD' or S.lang = 'BND';
end-proc;

// check all records (CHECK command)
dcl-proc chkAll export;
  dcl-pi *n int(10);
  end-pi;
  dcl-s j int(10);
  dcl-s n int(10);
  // the block structure tells subfields and parameters from operations
  if S.lang = 'R4';
    blkScan();
    bsOk = *on;
  endif;
  for j = 1 to nL;
    if LN(j).kind = ' ';
      lnSetMsg(j: '');
    endif;
  endfor;
  for j = 1 to nL;
    if LN(j).kind = ' ' and LN(j).mlen = 0;
      chkLine(j);
    endif;
  endfor;
  bsOk = *off;
  n = 0;
  for j = 1 to nL;
    if LN(j).kind = ' ' and LN(j).mlen > 0;
      n += 1;
    endif;
  endfor;
  return n;
end-proc;

//=====================================================================
// classes of records (colours), format lines and prompt formats
//=====================================================================
dcl-proc lineClass export;
  dcl-pi *n char(1);
    i int(10) const;
  end-pi;
  dcl-s t varchar(4096);
  dcl-s tt varchar(4096);
  t = lnGet(i);
  select;
  when S.lang = 'R4';
    if ffNow;
      tt = %trim(t);
      if %len(tt) >= 2 and %subst(tt: 1: 2) = '//';
        return 'C';
      endif;
      if %len(tt) >= 1 and %subst(tt: 1: 1) = '/';
        return 'P';
      endif;
      return ' ';
    endif;
    if sub(t: 7: 1) = '*';
      return 'C';
    endif;
    if sub(t: 6: 2) = ' /';
      return 'P';
    endif;
    if sub(t: 6: 2) = '  ';
      tt = %trim(sub(t: 8: 73));
      if %len(tt) >= 2 and %subst(tt: 1: 2) = '//';
        return 'C';
      endif;
    endif;
  when S.lang = 'R3' or S.lang = 'DDS';
    if sub(t: 7: 1) = '*';
      return 'C';
    endif;
    if sub(t: 7: 1) = '/';
      return 'P';
    endif;
  when S.lang = 'CLP' or S.lang = 'CLE' or S.lang = 'CMD' or
       S.lang = 'BND';
    tt = %trim(t);
    if %len(tt) >= 2 and %subst(tt: 1: 2) = '/*';
      return 'C';
    endif;
  when S.lang = 'SQL';
    tt = %trim(t);
    if %len(tt) >= 2 and %subst(tt: 1: 2) = '--';
      return 'C';
    endif;
  endsl;
  return ' ';
end-proc;

// format code of a record (for the format line and the prompt)
dcl-proc fmtCode export;
  dcl-pi *n varchar(4);
    i int(10) const;
  end-pi;
  dcl-s t varchar(4096);
  dcl-s c varchar(4096);
  dcl-s sp char(1);
  dcl-s op varchar(20);
  dcl-s p int(10);
  if i < 1 or i > nL;
    return '';
  endif;
  t = lnGet(i);
  select;
  when S.lang = 'R4';
    if ffNow;
      return '**';
    endif;
    sp = up(sub(t: 6: 1));
    if sub(t: 7: 1) = '*';
      return '*';
    endif;
    select;
    when sp = 'C';
      op = up(%trim(sub(t: 26: 10)));
      p = %scan('(': op);
      if p > 1;
        op = %subst(op: 1: p - 1);
      endif;
      if inList(R4EXT: op) or (op = '' and sub(t: 36: 45) <> ' ' and
         sub(t: 12: 14) = ' ');
        return 'CX';
      endif;
      return 'C';
    when sp = 'I';
      if sub(t: 7: 10) = ' ';
        return 'IX';
      endif;
      return 'I';
    when sp = 'O';
      if sub(t: 7: 10) = ' ';
        return 'OX';
      endif;
      return 'O';
    when sp = 'H' or sp = 'F' or sp = 'D' or sp = 'P';
      return sp;
    endsl;
    return '**';
  when S.lang = 'R3';
    sp = up(sub(t: 6: 1));
    if sub(t: 7: 1) = '*';
      return '*';
    endif;
    if %scan(sp: 'HFELICO') > 0 and sp <> ' ';
      return sp;
    endif;
    return '**';
  when S.lang = 'DDS';
    if sub(t: 7: 1) = '*';
      return '*';
    endif;
    return 'A';
  endsl;
  return '**';
end-proc;

dcl-proc plus;
  dcl-pi *n varchar(100);
    lbl varchar(40) const;
    n int(10) const;
  end-pi;
  dcl-s r varchar(100);
  r = lbl;
  if %len(r) > n;
    return %subst(r: 1: n);
  endif;
  dow %len(r) < n;
    r += '+';
  enddo;
  return r;
end-proc;

dcl-proc ruler export;
  dcl-pi *n varchar(4096);
    n int(10) const;
  end-pi;
  dcl-s r varchar(4096);
  dcl-s c int(10);
  r = '';
  for c = 1 to n;
    if %rem(c: 10) = 0;
      r += %subst(DIGITS: %rem(%div(c: 10): 10) + 1: 1);
    elseif %rem(c: 5) = 0;
      r += '+';
    else;
      r += '.';
    endif;
  endfor;
  return r;
end-proc;

// the format line, from position 1
dcl-proc fmtLine export;
  dcl-pi *n varchar(4096);
    code varchar(4) const;
  end-pi;
  dcl-s cm varchar(30);
  dcl-s r varchar(300);
  cm = 'Comments++++++++++++';
  select;
  when S.lang = 'R4';
    select;
    when code = 'H';
      r = '.....H' + plus('Keywords': 74) + cm;
    when code = 'F';
      r = '.....FFilename++IPEASFRlen+LKlen+AIDevice+.' + plus('Keywords': 37)
          + cm;
    when code = 'D';
      r = '.....DName+++++++++++ETDsFrom+++To/L+++IDc.' + plus('Keywords': 37)
          + cm;
    when code = 'I';
      r = '.....IFilename++SqNORiPos1+NCCPos2+NCCPos3+NCC' + blanksDots(34)
          + cm;
    when code = 'IX';
      r = '.....I..............Ext-field+Fmt+SPFrom+To+++DcField+++++++++' +
          'L1M1FrP1MnZr......' + cm;
    when code = 'C';
      r = '.....CL0N01Factor1+++++++Opcode&ExtFactor2+++++++Result++++++++' +
          'Len++D+HiLoEq....' + cm;
    when code = 'CX';
      r = '.....CL0N01Factor1+++++++Opcode&Ext' + plus('Extended-factor2': 45)
          + cm;
    when code = 'O';
      r = '.....OFilename++DF..N01N02N03Excnam++++B++A++Sb+Sa+' +
          blanksDots(29) + cm;
    when code = 'OX';
      r = '.....O..............N01N02N03Field+++++++++YB.End++P' +
          plus('Constant/editword/DTformat': 28) + cm;
    when code = 'P';
      r = '.....PName+++++++++++..B...................' + plus('Keywords': 37)
          + cm;
    when code = '*';
      r = '.....A*' + plus('Comment': 73) + cm;
    other;
      return ruler(MAXT);
    endsl;
  when S.lang = 'R3';
    select;
    when code = 'C';
      r = '.....CL0N01N02N03Factor1+++OpcdeFactor2+++ResultLenDHHiLoEq' +
          'Comments+++++++';
    when code = 'F';
      r = '.....FFilenameIPEAF....RlenLK1AIOvKlocEDevice+......KExit++' +
          'Entry+A....U1......';
    when code = 'I';
      r = '.....IFilenameSqNORiPos1NCCPos2NCCPos3NCC.PFromTo++DField+' +
          'L1M1FrPlMnZr......';
    when code = 'O';
      r = '.....OName++++DFBASbSaN01N02N03Field+YBEnd+PConstant/editword+' +
          '++++++++......';
    when code = 'E';
      r = '.....E....FromfileTofile++Name++N/rN/tbLenPDSArrnamLenPDSComments' +
          '+++++++++';
    when code = 'H';
      r = '.....H' + plus('Header': 74);
    other;
      return ruler(MAXT);
    endsl;
  when S.lang = 'DDS' and code = 'A';
    r = '.....A.N01N02N03T.Name++++++RLen++TDpBLinPos' + plus('Functions': 36)
        + cm;
  other;
    return ruler(MAXT);
  endsl;
  return r;
end-proc;

dcl-proc blanksDots;
  dcl-pi *n varchar(100);
    n int(10) const;
  end-pi;
  dcl-s r varchar(100);
  r = '';
  dow %len(r) < n;
    r += '.';
  enddo;
  return r;
end-proc;

// prompt format: label:from:length;...
dcl-proc promptTab export;
  dcl-pi *n varchar(2000);
    code varchar(4) const;
  end-pi;
  select;
  when S.lang = 'R4';
    select;
    when code = 'H';
      return 'Keywords:7:74;Comment:81:20';
    when code = 'F';
      return 'File name:7:10;File type (I O U C):17:1;' +
             'File designation:18:1;End of file:19:1;File addition:20:1;' +
             'Sequence:21:1;File format (F E):22:1;Record length:23:5;' +
             'Limits processing:28:1;Length of key or record address:29:5;' +
             'Record address type:34:1;File organization:35:1;' +
             'Device:36:7;Keywords:44:37;Comment:81:20';
    when code = 'D';
      return 'Name:7:15;External description (E):22:1;' +
             'Type of data structure:23:1;Definition type:24:2;' +
             'From position:26:7;To position / Length:33:7;' +
             'Internal data type:40:1;Decimal positions:41:2;' +
             'Keywords:44:37;Comment:81:20';
    when code = 'I';
      return 'File or record name:7:10;Sequence:17:2;Number:19:1;' +
             'Option:20:1;Record identifying indicator:21:2;' +
             'Record identification codes:23:24;Comment:81:20';
    when code = 'IX';
      return 'External field name:21:10;Data attributes:31:4;' +
             'Date/time separator:35:1;Data format:36:1;' +
             'From position:37:5;To position:42:5;Decimal positions:47:2;' +
             'Field name:49:14;Control level:63:2;Matching fields:65:2;' +
             'Field record relation:67:2;Field indicators:69:6;' +
             'Comment:81:20';
    when code = 'C';
      return 'Control level:7:2;Conditioning indicator:9:3;Factor 1:12:14;' +
             'Operation and extender:26:10;Factor 2:36:14;' +
             'Result field:50:14;Field length:64:5;Decimal positions:69:2;' +
             'Resulting indicator High:71:2;Resulting indicator Low:73:2;' +
             'Resulting indicator Equal:75:2;Comment:81:20';
    when code = 'CX';
      return 'Control level:7:2;Conditioning indicator:9:3;Factor 1:12:14;' +
             'Operation and extender:26:10;Extended factor 2:36:45;' +
             'Comment:81:20';
    when code = 'O';
      return 'File or record name:7:10;Type (H D T E):17:1;' +
             'Fetch / add / delete:18:3;Output indicators:21:9;' +
             'EXCEPT name:30:10;Space before:40:3;Space after:43:3;' +
             'Skip before:46:3;Skip after:49:3;Comment:81:20';
    when code = 'OX';
      return 'Output indicators:21:9;Field name:30:14;Edit code:44:1;' +
             'Blank after:45:1;End position:47:5;Data format:52:1;' +
             'Constant / edit word:53:28;Comment:81:20';
    when code = 'P';
      return 'Name:7:15;Begin / End (B E):24:1;Keywords:44:37;' +
             'Comment:81:20';
    when code = '*';
      return 'Comment:8:73';
    endsl;
  when S.lang = 'R3';
    select;
    when code = 'H';
      return 'Header data:7:68';
    when code = 'F';
      return 'File name:7:8;File type:15:1;File designation:16:1;' +
             'End of file:17:1;Sequence:18:1;File format:19:1;' +
             'Block length:20:4;Record length:24:4;Mode of processing:28:1;' +
             'Length of key field:29:2;Record address type:31:1;' +
             'File organization:32:1;Overflow indicator:33:2;' +
             'Key field start:35:4;Extension code:39:1;Device:40:7;' +
             'Continuation:53:1;Option or keyword:54:6;Entry:60:8;' +
             'File addition:66:1;File condition:71:2';
    when code = 'E';
      return 'From file:11:8;To file:19:8;Array or table name:27:6;' +
             'Entries per record:33:3;Entries per array:36:4;' +
             'Length of entry:40:3;Data format:43:1;Decimal positions:44:1;' +
             'Sequence:45:1;Alternate name:46:6;Alternate length:52:3;' +
             'Alternate data format:55:1;Alternate decimals:56:1;' +
             'Alternate sequence:57:1;Comment:58:17';
    when code = 'I';
      return 'File or record name:7:8;Sequence:15:2;Number:17:1;' +
             'Option:18:1;Record identifying indicator:19:2;' +
             'Record identification codes:21:21;Data format:43:1;' +
             'Field from:44:4;Field to:48:4;Decimal positions:52:1;' +
             'Field name:53:6;Control level:59:2;Matching fields:61:2;' +
             'Field record relation:63:2;Field indicators:65:6';
    when code = 'C';
      return 'Control level:7:2;Indicators 1:9:3;Indicators 2:12:3;' +
             'Indicators 3:15:3;Factor 1:18:10;Operation:28:5;' +
             'Factor 2:33:10;Result field:43:6;Field length:49:3;' +
             'Decimal positions:52:1;Half adjust:53:1;' +
             'Resulting indicator High:54:2;Resulting indicator Low:56:2;' +
             'Resulting indicator Equal:58:2;Comment:60:15';
    when code = 'O';
      return 'File or record name:7:8;Type:15:1;Fetch / add:16:1;' +
             'Space before:17:1;Space after:18:1;Skip before:19:2;' +
             'Skip after:21:2;Output indicators:23:9;' +
             'Field or EXCPT name:32:6;Edit code:38:1;Blank after:39:1;' +
             'End position:40:4;Data format:44:1;Constant or edit word:45:26';
    when code = '*';
      return 'Comment:8:67';
    endsl;
  when S.lang = 'DDS';
    select;
    when code = 'A';
      return 'And / Or:7:1;Indicators 1:8:3;Indicators 2:11:3;' +
             'Indicators 3:14:3;Name type:17:1;Name:19:10;Reference:29:1;' +
             'Length:30:5;Data type:35:1;Decimal positions:36:2;' +
             'Usage:38:1;Line:39:3;Position:42:3;Functions:45:36';
    when code = '*';
      return 'Comment:8:73';
    endsl;
  endsl;
  return '';
end-proc;

dcl-proc fmtList export;
  dcl-pi *n varchar(400);
  end-pi;
  select;
  when S.lang = 'R4';
    return 'H=Control F=File D=Definition I=Input record ' +
           'IX=Input field C=Calculation CX=Calculation extended ' +
           'factor 2 O=Output record OX=Output field P=Procedure ' +
           '*=Comment';
  when S.lang = 'R3';
    return 'H=Header F=File E=Extension I=Input C=Calculation ' +
           'O=Output *=Comment';
  when S.lang = 'DDS';
    return 'A=DDS specification *=Comment';
  endsl;
  return '';
end-proc;
