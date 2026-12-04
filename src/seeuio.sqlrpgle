**FREE
//=====================================================================
// SEEU module SEEUIO - members, stream files, settings file
// (bound into program SEEU; shared declarations in seeu.rpgleinc)
//=====================================================================
ctl-opt nomain option(*srcstmt:*nodebugio) bnddir('QC2LE')
        stgmdl(*teraspace) alloc(*teraspace) ccsid(*char: *jobrun);
/copy seeu.rpgleinc

//--- declarations used only in this module --------------------------
dcl-pr QUSRMBRD extpgm('QUSRMBRD');
  rcv char(256);
  len int(10) const;
  fmt char(8) const;
  qf char(20) const;
  mbr char(10) const;
  ovr char(1) const;
  err likeds(ErrX_t);
end-pr;
dcl-pr ifsRead int(10) extproc('read');
  fd int(10) value;
  buf pointer value;
  n uns(10) value;
end-pr;
dcl-pr errnoP pointer extproc('__errno');
end-pr;
dcl-pr strerror pointer extproc('strerror');
  n int(10) value;
end-pr;

dcl-c O_RDONLY 1;

exec sql set option commit = *none, naming = *sql,
                    closqlcsr = *endactgrp, datfmt = *iso;

//=====================================================================
// source members: information, lock, load, save
//=====================================================================

// language of a source type
dcl-proc langOf export;
  dcl-pi *n char(3);
    typ char(10) const;
  end-pi;
  dcl-s t char(10);
  t = up(typ);
  select;
  when t = 'RPGLE' or t = 'SQLRPGLE' or t = 'RPGLEINC' or t = 'RPGLEHDR'
       or t = 'RPGINC' or t = 'SQLRPGLEI';
    return 'R4';
  when t = 'RPG' or t = 'RPG38' or t = 'SQLRPG' or t = 'RPT' or t = 'RPG36'
       or t = 'RPT38' or t = 'RPT36' or t = 'SQLRPG38';
    return 'R3';
  when t = 'CLP' or t = 'CL' or t = 'CLP38' or t = 'CL38';
    return 'CLP';
  when t = 'CLLE' or t = 'CLLEINC';
    return 'CLE';
  when t = 'CMD' or t = 'CMD38';
    return 'CMD';
  when t = 'BND';
    return 'BND';
  when t = 'PF' or t = 'LF' or t = 'DSPF' or t = 'PRTF' or t = 'ICFF'
       or t = 'PF38' or t = 'LF38' or t = 'DSPF38' or t = 'PRTF38'
       or t = 'DSPF36' or t = 'MNUDDS';
    return 'DDS';
  when t = 'SQL';
    return 'SQL';
  endsl;
  return 'TXT';
end-proc;

dcl-proc capsDefault export;
  dcl-pi *n ind;
    lang char(3) const;
  end-pi;
  return lang = 'R3' or lang = 'DDS' or lang = 'CLP' or lang = 'CMD';
end-proc;

// library of a file through the library list
dcl-proc libOf export;
  dcl-pi *n char(10);
    lib char(10) const;
    file char(10) const;
  end-pi;
  dcl-s l char(10);
  dcl-s f char(10);
  dcl-s r char(10);
  if lib <> '*LIBL' and lib <> '*CURLIB' and lib <> ' ';
    return lib;
  endif;
  f = file;
  r = ' ';
  if lib = '*CURLIB';
    exec sql select coalesce(max(system_schema_name), ' ') into :r
             from qsys2.library_list_info where type = 'CURRENT';
    return r;
  endif;
  exec sql select t.system_table_schema into :r
           from qsys2.systables t join qsys2.library_list_info l
             on l.system_schema_name = t.system_table_schema
           where t.system_table_name = :f
           order by l.ordinal_position
           fetch first 1 row only;
  if sqlcode <> 0;
    r = ' ';
  endif;
  return r;
end-proc;

// record (data) length and CCSID of a source file; *off if none
dcl-proc fileInfo export;
  dcl-pi *n ind;
    lib char(10) const;
    file char(10) const;
    dlen int(10);
    ccsid int(10);
  end-pi;
  dcl-s l char(10);
  dcl-s f char(10);
  dcl-s n int(10);
  dcl-s c int(10);
  dcl-s q varchar(80);
  l = lib;
  f = file;
  exec sql select length, coalesce(ccsid, 65535) into :n, :c
           from qsys2.syscolumns
           where system_table_schema = :l and system_table_name = :f
             and system_column_name = 'SRCDTA';
  if sqlcode <> 0;
    // not in the catalog (QTEMP): describe the column of the file
    q = 'select srcdta from "' + %trim(l) + '"."' + %trim(f) + '"';
    exec sql allocate descriptor local 'FI' with max 2;
    exec sql prepare fis from :q;
    if sqlcode <> 0;
      exec sql deallocate descriptor local 'FI';
      return *off;
    endif;
    exec sql describe fis using sql descriptor local 'FI';
    exec sql get descriptor local 'FI' value 1 :n = length, :c = db2_ccsid;
    if sqlcode <> 0;
      exec sql deallocate descriptor local 'FI';
      return *off;
    endif;
    exec sql deallocate descriptor local 'FI';
    if c = 0;
      c = 65535;
    endif;
  endif;
  dlen = n;
  ccsid = c;
  return *on;
end-proc;

dcl-proc mbrInfo export;
  dcl-pi *n ind;
    lib char(10) const;
    file char(10) const;
    mbr char(10) const;
    typ char(10);
    txt char(50);
  end-pi;
  dcl-ds r qualified;
    bret int(10);
    bavl int(10);
    file char(10);
    lib char(10);
    mbr char(10);
    attr char(10);
    stype char(10);
    crt char(13);
    chg char(13);
    text char(50);
    srcf char(1);
    rest char(121);
  end-ds;
  ErrX.prov = 256;
  monitor;
    QUSRMBRD(r: %size(r): 'MBRD0100': file + lib: mbr: '0': ErrX);
  on-error;
    return *off;
  endmon;
  if ErrX.avail > 0;
    return *off;
  endif;
  typ = r.stype;
  txt = r.text;
  return *on;
end-proc;

// the source of an ILE object, as a compiler of an OPM object records it
// (DSPOBJD "Source file", "Member" and the change date of the member):
// QLICOBJD keys 1 and 2. '' when done, else the message id.
dcl-proc setObjSrc export;
  dcl-pi *n varchar(7);
    lib char(10) const;
    obj char(10) const;
    typ char(10) const;
    srcLib char(10) const;
    srcFile char(10) const;
    mbr char(10) const;
  end-pi;
  dcl-pr QLICOBJD extpgm('QLICOBJD');
    rlib char(10);
    qobj char(20) const;
    otyp char(10) const;
    info char(100) const options(*varsize);
    err likeds(ErrX_t);
  end-pr;
  dcl-ds m qualified;
    bret int(10);
    bavl int(10);
    file char(10);
    lib char(10);
    mbr char(10);
    attr char(10);
    stype char(10);
    crt char(13);
    chg char(13);
    rest char(172);
  end-ds;
  dcl-ds ci qualified;
    n int(10) inz(2);
    k1 int(10) inz(1);
    l1 int(10) inz(30);
    src char(30);
    k2 int(10) inz(2);
    l2 int(10) inz(13);
    dt char(13);
  end-ds;
  dcl-s rlib char(10);
  ErrX.prov = 256;
  ErrX.avail = 0;
  monitor;
    QUSRMBRD(m: %size(m): 'MBRD0100': srcFile + srcLib: mbr: '0': ErrX);
  on-error;
    return 'QUSRMBRD';
  endmon;
  if ErrX.avail > 0;
    return ErrX.msgid;
  endif;
  ci.src = m.file + m.lib + m.mbr;
  ci.dt = m.chg;
  ErrX.prov = 256;
  ErrX.avail = 0;
  monitor;
    QLICOBJD(rlib: obj + lib: typ: ci: ErrX);
  on-error;
    return 'QLICOBJD';
  endmon;
  if ErrX.avail > 0;
    return ErrX.msgid;
  endif;
  return '';
end-proc;

//---------------------------------------------------------------------
// /COPY member without a library, as the compiler looks for it: every
// file of that name in the library list, in order, until one has the
// member (' ' = none has it)
//---------------------------------------------------------------------
dcl-proc libOfMbr export;
  dcl-pi *n char(10);
    file char(10) const;
    mbr char(10) const;
  end-pi;
  dcl-s f char(10);
  dcl-s l char(10);
  dcl-s typ char(10);
  dcl-s txt char(50);
  f = file;
  // every library of the list (QTEMP too, that the catalog does not
  // show): QUSRMBRD fails at once where there is no such file
  exec sql declare cml cursor for
    select system_schema_name
      from qsys2.library_list_info
      order by ordinal_position;
  exec sql open cml;
  dow *on;
    exec sql fetch cml into :l;
    if sqlcode <> 0;
      leave;
    endif;
    if mbrInfo(l: f: mbr: typ: txt);
      exec sql close cml;
      return l;
    endif;
  enddo;
  exec sql close cml;
  return ' ';
end-proc;

// what to say when the compiler would not find a /COPY member, with a
// hint when the file of the session has it
dcl-proc copyMiss export;
  dcl-pi *n varchar(200);
    file char(10) const;
    mbr char(10) const;
  end-pi;
  dcl-s m varchar(200);
  dcl-s typ char(10);
  dcl-s txt char(50);
  // short enough for the message line, names of 10 included
  m = 'No ' + %trim(file) + ' of *LIBL has ' + %trim(mbr) + '.';
  if not S.stmf and S.file <> file and S.lib <> ' ' and
     mbrInfo(S.lib: S.file: mbr: typ: txt);
    // the file of the session has it: name its library only when the
    // library list would not find it there first
    if libOfMbr(S.file: mbr) = S.lib;
      m += ' Try /COPY ' + %trim(S.file) + ',' + %trim(mbr);
    else;
      m += ' Try /COPY ' + %trim(S.lib) + '/' + %trim(S.file) + ',' +
           %trim(mbr);
    endif;
  endif;
  return m;
end-proc;


dcl-proc qq export;
  dcl-pi *n varchar(200);
    s varchar(100) const;
  end-pi;
  dcl-s r varchar(200);
  dcl-s i int(10);
  r = '';
  for i = 1 to %len(s);
    r += %subst(s: i: 1);
    if %subst(s: i: 1) = QUOTE;
      r += QUOTE;
    endif;
  endfor;
  return r;
end-proc;

dcl-proc lockMbr export;
  dcl-pi *n ind;
  end-pi;
  if cl('ALCOBJ OBJ((' + %trim(S.lib) + '/' + %trim(S.file) +
        ' *FILE *EXCLRD ' + %trim(S.mbr) + ')) WAIT(0)');
    S.locked = *on;
    return *on;
  endif;
  return *off;
end-proc;

dcl-proc unlockMbr export;
  if S.locked and not S.stmf;
    cl('DLCOBJ OBJ((' + %trim(S.lib) + '/' + %trim(S.file) +
       ' *FILE *EXCLRD ' + %trim(S.mbr) + '))');
    S.locked = *off;
  endif;
end-proc;

dcl-proc loadMember export;
  dcl-pi *n ind;
  end-pi;
  dcl-s st varchar(400);
  dcl-s n int(10);
  dcl-s j int(10);
  exec sql drop alias qtemp.seeua;
  st = 'CREATE ALIAS QTEMP.SEEUA FOR "' + %trim(S.lib) + '"."' +
       %trim(S.file) + '"("' + %trim(S.mbr) + '")';
  exec sql execute immediate :st;
  if sqlcode < 0;
    msg = 'Member cannot be read: SQL' + %char(sqlcode);
    return *off;
  endif;
  st = 'SELECT SRCSEQ, SRCDAT, SRCDTA FROM QTEMP.SEEUA ' +
       'ORDER BY RRN(QTEMP.SEEUA)';
  exec sql prepare SSEL from :st;
  if sqlcode < 0;
    msg = 'Member cannot be read: SQL' + %char(sqlcode);
    return *off;
  endif;
  exec sql declare CSRL cursor for SSEL;
  exec sql open CSRL;
  if sqlcode < 0;
    msg = 'Member cannot be read: SQL' + %char(sqlcode);
    return *off;
  endif;
  dow *on;
    exec sql fetch CSRL for 500 rows into :RW;
    if sqlcode < 0;
      msg = 'Member cannot be read: SQL' + %char(sqlcode);
      exec sql close CSRL;
      return *off;
    endif;
    n = sqler3;
    if n > 0;
      if not lnEnsure(nL + n);
        msg = 'The member has more than ' + n2s(MAXL) +
              ' records: only the first ones are shown, browse only.';
        S.browse = *on;
        leave;
      endif;
      for j = 1 to n;
        nL += 1;
        clear LN(nL);
        LN(nL).txt = *null;
        LN(nL).msg = *null;
        LN(nL).seq = %int(RW(j).sq * 100);
        LN(nL).dat = RW(j).dt;
        lnSet(nL: RW(j).tx);
      endfor;
    endif;
    if n < 500 or sqlcode = 100;
      leave;
    endif;
  enddo;
  exec sql close CSRL;
  exec sql drop alias qtemp.seeua;
  return *on;
end-proc;

// write the buffer into a member (through a work member and CPYSRCF)
dcl-proc saveMember export;
  dcl-pi *n ind;
    lib char(10) const;
    file char(10) const;
    mbr char(10) const;
    typ char(10) const;
    txt char(50) const;
  end-pi;
  dcl-s ml int(10);
  dcl-s cc int(10);
  dcl-s j int(10);
  dcl-s n int(10);
  dcl-s cnt int(10);
  dcl-s st varchar(400);
  dcl-s t varchar(4096);
  dcl-s otyp char(10);
  dcl-s otxt char(50);
  dcl-s exists ind;
  if not fileInfo(lib: file: ml: cc);
    msg = 'File ' + %trim(lib) + '/' + %trim(file) +
          ' not found or not a source file.';
    return *off;
  endif;
  for j = 1 to nL;
    if LN(j).kind = ' ' and LN(j).len > ml;
      msg = 'Record ' + %trim(seqTxt(j)) + ' is longer than the ' +
            n2s(ml) + ' characters of the records of ' + %trim(file) + '.';
      S.csrIdx = j;
      return *off;
    endif;
  endfor;
  // sequence numbers must ascend
  n = 0;
  for j = 1 to nL;
    if LN(j).kind = ' ';
      if LN(j).seq <= n or LN(j).seq > 999999;
        reseqAll(100: 100);
        leave;
      endif;
      n = LN(j).seq;
    endif;
  endfor;
  exists = mbrInfo(lib: file: mbr: otyp: otxt);
  cl('DLTF FILE(QTEMP/SEEUW)');
  if not cl('CRTSRCPF FILE(QTEMP/SEEUW) RCDLEN(' + n2s(ml + 12) +
            ') MBR(SEEUW) CCSID(' + n2s(cc) + ') TEXT(''SEEU work file'')');
    msg = 'Work file cannot be created: ' + msgText(lastMsgId: '');
    return *off;
  endif;
  exec sql drop alias qtemp.seeub;
  exec sql create alias qtemp.seeub for qtemp.seeuw (seeuw);
  cnt = 0;
  n = 0;
  for j = 1 to nL;
    if LN(j).kind <> ' ';
      iter;
    endif;
    n += 1;
    RW(n).sq = LN(j).seq / 100;
    RW(n).dt = LN(j).dat;
    RW(n).tx = lnGet(j);
    if n = 500;
      exec sql insert into qtemp.seeub (srcseq, srcdat, srcdta)
               500 rows values(:RW);
      if sqlcode < 0;
        msg = 'Work member cannot be written: SQL' + %char(sqlcode);
        return *off;
      endif;
      cnt += n;
      n = 0;
    endif;
  endfor;
  if n > 0;
    exec sql insert into qtemp.seeub (srcseq, srcdat, srcdta)
             :n rows values(:RW);
    if sqlcode < 0;
      msg = 'Work member cannot be written: SQL' + %char(sqlcode);
      return *off;
    endif;
    cnt += n;
  endif;
  exec sql drop alias qtemp.seeub;
  if cnt = 0;
    if exists;
      if not cl('CLRPFM FILE(' + %trim(lib) + '/' + %trim(file) +
                ') MBR(' + %trim(mbr) + ')');
        msg = 'Member cannot be cleared: ' + msgText(lastMsgId: '');
        return *off;
      endif;
    else;
      if not cl('ADDPFM FILE(' + %trim(lib) + '/' + %trim(file) +
                ') MBR(' + %trim(mbr) + ') SRCTYPE(' + %trim(typ) + ')');
        msg = 'Member cannot be created: ' + msgText(lastMsgId: '');
        return *off;
      endif;
    endif;
  else;
    if not cl('CPYSRCF FROMFILE(QTEMP/SEEUW) TOFILE(' + %trim(lib) + '/' +
              %trim(file) + ') FROMMBR(SEEUW) TOMBR(' + %trim(mbr) +
              ') MBROPT(*REPLACE)');
      msg = 'Member cannot be saved: ' + msgText(lastMsgId: '');
      return *off;
    endif;
  endif;
  st = 'CHGPFM FILE(' + %trim(lib) + '/' + %trim(file) + ') MBR(' +
       %trim(mbr) + ') SRCTYPE(' + %trim(typ) + ') TEXT(''' +
       qq(%trimr(txt)) + ''')';
  if %trimr(typ) = '';
    st = 'CHGPFM FILE(' + %trim(lib) + '/' + %trim(file) + ') MBR(' +
         %trim(mbr) + ') TEXT(''' + qq(%trimr(txt)) + ''')';
  endif;
  cl(st);
  cl('DLTF FILE(QTEMP/SEEUW)');
  for j = 1 to nL;
    LN(j).chg = ' ';
  endfor;
  return *on;
end-proc;

//=====================================================================
// stream files
//=====================================================================
dcl-proc errnoTxt export;
  dcl-pi *n varchar(120);
  end-pi;
  dcl-s p pointer;
  dcl-s e int(10) based(p);
  dcl-s n int(10);
  p = errnoP();
  n = e;
  return 'errno ' + %char(n) + ' ' + %str(strerror(n): 100);
end-proc;

dcl-proc errnoVal;
  dcl-pi *n int(10);
  end-pi;
  dcl-s p pointer;
  dcl-s e int(10) based(p);
  p = errnoP();
  return e;
end-proc;

dcl-proc expandTabs;
  dcl-pi *n varchar(4096);
    t varchar(4096) const;
    cnt int(10);
  end-pi;
  dcl-s r varchar(4096);
  dcl-s i int(10);
  dcl-s c char(1);
  dcl-s tw int(10);
  if %scan(x'05': t) = 0;
    return t;
  endif;
  tw = D.tabw;
  if tw < 1;
    tw = 8;
  endif;
  r = '';
  for i = 1 to %len(t);
    c = %subst(t: i: 1);
    if c = x'05';
      cnt += 1;
      dow %len(r) < 4096;
        r += ' ';
        if %rem(%len(r): tw) = 0;
          leave;
        endif;
      enddo;
    elseif %len(r) < 4096;
      r += c;
    endif;
  endfor;
  return r;
end-proc;

dcl-proc addStmfLine;
  dcl-pi *n ind;
    t varchar(4096) const;
    tabs int(10);
    crs int(10);
  end-pi;
  dcl-s x varchar(4096);
  x = t;
  if %len(x) > 0 and %subst(x: %len(x): 1) = x'0D';
    crs += 1;
    x = %subst(x: 1: %len(x) - 1);
  endif;
  x = expandTabs(x: tabs);
  if not lnEnsure(nL + 1);
    return *off;
  endif;
  nL += 1;
  clear LN(nL);
  LN(nL).txt = *null;
  LN(nL).msg = *null;
  lnSet(nL: x: *on);
  return *on;
end-proc;

dcl-proc loadStmf export;
  dcl-pi *n ind;
  end-pi;
  dcl-s fd int(10);
  dcl-s p pointer;
  dcl-s B char(65535) based(p);
  dcl-s n int(10);
  dcl-s i int(10);
  dcl-s st int(10);
  dcl-s part varchar(4096);
  dcl-s tabs int(10);
  dcl-s crs int(10);
  dcl-s lines int(10);
  dcl-s longs int(10);
  dcl-s subs int(10);
  dcl-s seg int(10);
  fd = ifsOpen(S.path: O_RDONLY + O_TEXTDATA + O_CCSID: 0: jobCcsid);
  if fd < 0;
    if errnoVal() = 3025;
      S.isNew = *on;
      return *on;
    endif;
    msg = 'Stream file cannot be opened: ' + errnoTxt();
    return *off;
  endif;
  p = %alloc(65535);
  part = '';
  dow *on;
    n = ifsRead(fd: p: 65535);
    if n <= 0;
      leave;
    endif;
    st = 1;
    dow st <= n;
      i = %scan(x'25': B: st);
      if i = 0 or i > n;
        seg = n - st + 1;
        if %len(part) + seg > 4096;
          if %len(part) < 4096;
            part += %subst(B: st: 4096 - %len(part));
          endif;
          longs += 1;
        else;
          part += %subst(B: st: seg);
        endif;
        leave;
      endif;
      seg = i - st;
      if %len(part) + seg > 4096;
        if %len(part) < 4096;
          part += %subst(B: st: 4096 - %len(part));
        endif;
        longs += 1;
      elseif seg > 0;
        part += %subst(B: st: seg);
      endif;
      if %scan(x'3F': part) > 0;
        subs += 1;
      endif;
      if not addStmfLine(part: tabs: crs);
        S.browse = *on;
        leave;
      endif;
      lines += 1;
      part = '';
      st = i + 1;
    enddo;
  enddo;
  if %len(part) > 0;
    addStmfLine(part: tabs: crs);
    lines += 1;
  endif;
  ifsClose(fd);
  dealloc(n) p;
  S.crlf = (crs > 0 and crs * 2 >= lines);
  if longs > 0;
    S.browse = *on;
    msg = n2s(longs) + ' lines are longer than ' + n2s(MAXT) +
          ' characters and were cut: the file is shown for browse only.';
  elseif subs > 0;
    msg = n2s(subs) + ' lines have characters that the job CCSID ' +
          n2s(jobCcsid) + ' cannot show; saving would replace them.';
  elseif tabs > 0;
    msg = n2s(tabs) + ' tab characters were expanded to blanks (SET TABW).';
  endif;
  return *on;
end-proc;

dcl-proc saveStmf export;
  dcl-pi *n ind;
    path varchar(512) const;
    newCcsid int(10) const;
  end-pi;
  dcl-s fd int(10);
  dcl-s p pointer;
  dcl-s B char(65535) based(p);
  dcl-s n int(10);
  dcl-s j int(10);
  dcl-s t varchar(4096);
  dcl-s eol varchar(2);
  if S.crlf;
    eol = x'0D25';
  else;
    eol = x'25';
  endif;
  if ifsAccess(path: 0) = 0;
    fd = ifsOpen(path: O_WRONLY + O_TRUNC + O_TEXTDATA + O_CCSID: 0:
                 jobCcsid);
  else;
    fd = ifsOpen(path: O_WRONLY + O_CREAT + O_TRUNC + O_CCSID +
                 O_TEXTDATA + O_TEXT_CREAT: 420: newCcsid: jobCcsid);
  endif;
  if fd < 0;
    msg = 'Stream file cannot be written: ' + errnoTxt();
    return *off;
  endif;
  p = %alloc(65535);
  n = 0;
  for j = 1 to nL;
    if LN(j).kind <> ' ';
      iter;
    endif;
    t = lnGet(j) + eol;
    if n + %len(t) > 65535;
      ifsWrite(fd: p: n);
      n = 0;
    endif;
    %subst(B: n + 1: %len(t)) = t;
    n += %len(t);
  endfor;
  if n > 0;
    if ifsWrite(fd: p: n) < 0;
      msg = 'Stream file cannot be written: ' + errnoTxt();
      ifsClose(fd);
      dealloc(n) p;
      return *off;
    endif;
  endif;
  ifsClose(fd);
  dealloc(n) p;
  for j = 1 to nL;
    LN(j).chg = ' ';
  endfor;
  return *on;
end-proc;

//=====================================================================
// settings file ~/.seeurc (key=value)
//=====================================================================
dcl-proc rcPath;
  dcl-pi *n varchar(160);
  end-pi;
  return homeDir + '/.seeurc';
end-proc;

dcl-proc rcLoad export;
  dcl-s fd int(10);
  dcl-s p pointer;
  dcl-s B char(8192) based(p);
  dcl-s n int(10);
  dcl-s i int(10);
  dcl-s st int(10);
  dcl-s rl varchar(600);
  dcl-s k varchar(20);
  dcl-s v varchar(580);
  dcl-s e int(10);
  if homeDir = '';
    return;
  endif;
  fd = ifsOpen(rcPath(): O_RDONLY + O_TEXTDATA + O_CCSID: 0: jobCcsid);
  if fd < 0;
    return;
  endif;
  p = %alloc(8192);
  n = ifsRead(fd: p: 8192);
  ifsClose(fd);
  st = 1;
  dow n > 0 and st <= n;
    i = %scan(x'25': B: st);
    if i = 0 or i > n;
      i = n + 1;
    endif;
    if i > st;
      rl = %subst(B: st: %min(i - st: 600));
      e = %scan('=': rl);
      if e > 1;
        k = up(%trim(%subst(rl: 1: e - 1)));
        if e < %len(rl);
          v = %trim(%subst(rl: e + 1));
        else;
          v = '';
        endif;
        select;
        when k = 'SRCFILE';
          prvFile = v;
        when k = 'SRCMBR';
          prvMbr = v;
        when k = 'STMF';
          prvStmf = v;
        when k = 'ROLL';
          D.roll = v;
        when k = 'SYNTAX';
          D.syntax = (v = 'Y');
        when k = 'FULL';
          D.full = (v = 'Y');
        when k = 'MATCH';
          D.match = (v = 'Y');
        when k = 'SHIFT';
          D.shift = (v = 'Y');
        when k = 'COLOR';
          D.color = (v = 'Y');
        when k = 'DSPSIZ';
          D.dsp = v;
        when k = 'TABW';
          D.tabw = toInt(v: 8);
        when k = 'CLFMT';
          D.clFmt = (v = 'Y');
        when k = 'ENTER';
          if v = 'N' or v = 'S';
            D.enter = v;
          endif;
        when k = 'MHL';
          if %len(v) = 1 and %scan(v: '01234') > 0;
            D.mhl = v;
          endif;
        when k = 'INDW';
          D.indw = %max(0: %min(8: toInt(v: 2)));
        when k = 'LINTOFF';
          D.lintOff = sub(up(v): 1: 120);
        endsl;
      endif;
    endif;
    st = i + 1;
  enddo;
  dealloc(n) p;
end-proc;

dcl-proc yn export;
  dcl-pi *n char(1);
    b ind const;
  end-pi;
  if b;
    return 'Y';
  endif;
  return 'N';
end-proc;

dcl-proc rcSave export;
  dcl-s fd int(10);
  dcl-s t varchar(2000);
  if homeDir = '' or ifsAccess(homeDir: 0) <> 0;
    return;
  endif;
  t = 'SRCFILE=' + %trimr(prvFile) + x'25' +
      'SRCMBR=' + %trimr(prvMbr) + x'25' +
      'STMF=' + prvStmf + x'25' +
      'ROLL=' + %trim(D.roll) + x'25' +
      'SYNTAX=' + yn(D.syntax) + x'25' +
      'FULL=' + yn(D.full) + x'25' +
      'MATCH=' + yn(D.match) + x'25' +
      'SHIFT=' + yn(D.shift) + x'25' +
      'COLOR=' + yn(D.color) + x'25' +
      'DSPSIZ=' + %trim(D.dsp) + x'25' +
      'TABW=' + n2s(D.tabw) + x'25' +
      'CLFMT=' + yn(D.clFmt) + x'25' +
      'ENTER=' + D.enter + x'25' +
      'INDW=' + n2s(D.indw) + x'25' +
      'MHL=' + D.mhl + x'25' +
      'LINTOFF=' + D.lintOff + x'25';
  if ifsAccess(rcPath(): 0) = 0;
    fd = ifsOpen(rcPath(): O_WRONLY + O_TRUNC + O_TEXTDATA + O_CCSID: 0:
                 jobCcsid);
  else;
    fd = ifsOpen(rcPath(): O_WRONLY + O_CREAT + O_TRUNC + O_CCSID +
                 O_TEXTDATA + O_TEXT_CREAT: 384: 1208: jobCcsid);
  endif;
  if fd < 0;
    return;
  endif;
  ifsWrite(fd: %addr(t: *data): %len(t));
  ifsClose(fd);
end-proc;
