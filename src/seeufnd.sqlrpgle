**FREE
//=====================================================================
// SEEU module SEEUFND - SEARCH across members and stream files
// (bound into program SEEU; shared declarations in seeu.rpgleinc)
//
// Members are read with record I/O (_Ropen "rr, blkrcd=Y" + blocked
// reads): no alias, no copy, one open per member. The members come
// from QSYS2.SYSPARTITIONSTAT (only source files), stream files from
// QSYS2.IFS_OBJECT_STATISTICS (a directory and its subdirectories).
// The hits go into a window; Enter opens the source in a tab on the
// record, with the string as find string (F16 = next in that source).
//=====================================================================
ctl-opt nomain option(*srcstmt:*nodebugio) bnddir('QC2LE')
        stgmdl(*teraspace) alloc(*teraspace) ccsid(*char: *jobrun);
/copy seeu.rpgleinc

// record I/O of the C run time (QSYSINC/H RECIO)
dcl-pr Ropen pointer extproc('_Ropen');
  fn pointer value options(*string);
  md pointer value options(*string);
end-pr;
// _Rreadn is a macro for __reads(..., 0x03)
dcl-pr Rreads pointer extproc('__reads');
  fp pointer value;
  buf pointer value;
  sz uns(10) value;
  opt int(10) value;
  dir char(1) value;
end-pr;
dcl-pr Rclose int(10) extproc('_Rclose');
  fp pointer value;
end-pr;
dcl-c R_DFT 184549632;               // __DFT = x'0B000100'
dcl-ds FB qualified based(pFB);      // _RIOFB_T
  key pointer;
  sysparm pointer;
  rrn uns(10);
  nbytes int(10);
end-ds;
dcl-s pFB pointer;

dcl-pr ifsRead int(10) extproc('read');
  fd int(10) value;
  buf pointer value;
  n uns(10) value;
end-pr;
dcl-c O_RDONLY 1;

// the sources with hits, and the hits
dcl-c MAXHIT 2000;
dcl-ds SR qualified dim(2000);
  stmf ind;
  lib char(10);
  file char(10);
  mbr char(10);
  path varchar(512);
end-ds;
dcl-s nSR int(10);
dcl-s hSrc int(10) dim(2000);
dcl-s hKey int(10) dim(2000);        // sequence * 100, or line number
dcl-s hTxt varchar(200) dim(2000);
dcl-s nHit int(10);
dcl-s hPos int(10);
// the last search
dcl-s qStr varchar(80);
dcl-s qUp varchar(80);
dcl-s qCase ind;
dcl-s qWord ind;
dcl-s qTitle varchar(132);
dcl-s qWide ind;                     // hits in more than one file
dcl-s nSrc int(10);                  // sources read
dcl-s nRec int(10);                  // records read
dcl-s nErr int(10);                  // sources that could not be read
dcl-s full ind;
dcl-s curSrc int(10);                // SR entry of the source being read

exec sql set option commit = *none, naming = *sql,
                    closqlcsr = *endactgrp, datfmt = *iso;

//---------------------------------------------------------------------
// does a record match? (the record as it is; up() when case is not
// to be matched)
//---------------------------------------------------------------------
dcl-proc hit;
  dcl-pi *n ind;
    t varchar(4096) const;
  end-pi;
  dcl-s u varchar(4096);
  dcl-s p int(10);
  dcl-s e int(10);
  if qCase;
    u = t;
  else;
    u = up(t);
  endif;
  p = %scan(qUp: u);
  if not qWord;
    return p > 0;
  endif;
  dow p > 0;
    e = p + %len(qUp);
    if (p = 1 or not isNameCh(%subst(u: p - 1: 1))) and
       (e > %len(u) or not isNameCh(%subst(u: e: 1)));
      return *on;
    endif;
    if e > %len(u);
      leave;
    endif;
    p = %scan(qUp: u: p + 1);
  enddo;
  return *off;
end-proc;

dcl-proc addHit;
  dcl-pi *n;
    key int(10) const;
    t varchar(4096) const;
  end-pi;
  if nHit >= MAXHIT;
    full = *on;
    return;
  endif;
  nHit += 1;
  hSrc(nHit) = curSrc;
  hKey(nHit) = key;
  hTxt(nHit) = sub(%trim(t): 1: 200);
end-proc;

// a new source with hits (once per source, at its first hit)
dcl-proc newSrc;
  dcl-pi *n;
    isStmf ind const;
    lib char(10) const;
    file char(10) const;
    mbr char(10) const;
    path varchar(512) const;
  end-pi;
  if nSR >= %elem(SR);
    full = *on;
    return;
  endif;
  nSR += 1;
  SR(nSR).stmf = isStmf;
  SR(nSR).lib = lib;
  SR(nSR).file = file;
  SR(nSR).mbr = mbr;
  SR(nSR).path = path;
  curSrc = nSR;
end-proc;

//---------------------------------------------------------------------
// one member
//---------------------------------------------------------------------
dcl-proc srchMbr;
  dcl-pi *n;
    lib char(10) const;
    file char(10) const;
    mbr char(10) const;
  end-pi;
  dcl-s fp pointer;
  dcl-ds rb qualified;
    seq zoned(6: 2) pos(1);
    all char(32766) pos(1);
  end-ds;
  dcl-s n int(10);
  dcl-s first ind;
  dcl-s k int(10);
  fp = Ropen(%trim(lib) + '/' + %trim(file) + '(' + %trim(mbr) + ')':
             'rr, blkrcd=Y');
  if fp = *null;
    nErr += 1;
    return;
  endif;
  nSrc += 1;
  first = *on;
  monitor;
    dow not full;
      pFB = Rreads(fp: %addr(rb): %size(rb): R_DFT: x'03');
      if pFB = *null;
        leave;
      endif;
      n = FB.nbytes;
      if n <= 12;
        leave;
      endif;
      nRec += 1;
      n = %min(n - 12: 4096);
      if hit(%subst(rb.all: 13: n));
        if first;
          newSrc(*off: lib: file: mbr: '');
          first = *off;
        endif;
        monitor;
          k = %int(rb.seq * 100);
        on-error;
          k = 0;
        endmon;
        addHit(k: %subst(rb.all: 13: n));
      endif;
    enddo;
  on-error;
    nErr += 1;
  endmon;
  Rclose(fp);
end-proc;

//---------------------------------------------------------------------
// one stream file (text, converted to the job CCSID)
//---------------------------------------------------------------------
dcl-proc srchStmf;
  dcl-pi *n;
    path varchar(512) const;
  end-pi;
  dcl-s fd int(10);
  dcl-s p pointer;
  dcl-s B char(65535) based(p);
  dcl-s n int(10);
  dcl-s st int(10);
  dcl-s i int(10);
  dcl-s line int(10);
  dcl-s part varchar(4096);
  dcl-s first ind;
  fd = ifsOpen(path: O_RDONLY + O_TEXTDATA + O_CCSID: 0: jobCcsid);
  if fd < 0;
    nErr += 1;
    return;
  endif;
  nSrc += 1;
  first = *on;
  p = %alloc(65535);
  part = '';
  line = 0;
  dow not full;
    n = ifsRead(fd: p: 65535);
    if n <= 0;
      leave;
    endif;
    st = 1;
    dow st <= n and not full;
      i = %scan(x'25': B: st);
      if i = 0 or i > n;
        if %len(part) + n - st + 1 <= 4096;
          part += %subst(B: st: n - st + 1);
        endif;
        leave;
      endif;
      if i > st and %len(part) + i - st <= 4096;
        part += %subst(B: st: i - st);
      endif;
      line += 1;
      nRec += 1;
      if hit(part);
        if first;
          newSrc(*on: ' ': ' ': ' ': path);
          first = *off;
        endif;
        addHit(line: %trimr(part: x'0D'));
      endif;
      part = '';
      st = i + 1;
    enddo;
  enddo;
  if part <> '' and not full;
    line += 1;
    if hit(part);
      if first;
        newSrc(*on: ' ': ' ': ' ': path);
      endif;
      addHit(line: part);
    endif;
  endif;
  dealloc(n) p;
  ifsClose(fd);
end-proc;

// stream files that are worth reading as text
dcl-proc textFile;
  dcl-pi *n ind;
    path varchar(512) const;
  end-pi;
  dcl-s p int(10);
  dcl-s e varchar(20);
  if %scan('/.': path) > 0;
    return *off;
  endif;
  p = %scanr('.': path);
  if p = 0 or p < %scanr('/': path);
    return *on;
  endif;
  e = ' ' + %xlate(UPPERS: LOWERS: %subst(path: p + 1)) + ' ';
  return %scan(e: ' rpgle sqlrpgle rpgleinc rpginc rpg sqlrpg clle clp cl ' +
               'cmd dspf prtf pf lf sql c h cpp cbl cblle sqlcblle bnd ' +
               'txt md java js ts json xml yaml yml sh py php html css ' +
               'csv ini cfg conf properties ') > 0;
end-proc;

// the generic name of SEARCH ('*ALL', 'ABC*') as LIKE pattern
dcl-proc likeOf;
  dcl-pi *n varchar(40);
    pat varchar(40) const;
    upper ind const;
  end-pi;
  dcl-s r varchar(40);
  r = %trim(pat);
  if r = '' or up(r) = '*ALL' or r = '*';
    return '%';
  endif;
  if upper;
    r = up(r);
  endif;
  r = %scanrpl('*': '%': r);
  return r;
end-proc;

//---------------------------------------------------------------------
// SEARCH: op S search, L show the last list, N next hit
//---------------------------------------------------------------------
dcl-proc search export;
  dcl-pi *n;
    op char(1) const;
    str varchar(80) const;
    scope varchar(512) const;
    pat varchar(40) const;
    cs char(1) const;
    wd char(1) const;
  end-pi;
  dcl-s sc varchar(512);
  dcl-s rest varchar(512);
  dcl-s lib char(10);
  dcl-s fil char(10);
  dcl-s mbr char(10);
  dcl-s lk varchar(40);
  dcl-s path varchar(1024);
  dcl-s pathU varchar(1024) ccsid(*utf8);
  dcl-s p int(10);
  dcl-s t0 timestamp;
  dcl-s ms int(20);
  dcl-s n int(10);
  dcl-s sz int(20);
  if op = 'L';
    showHits();
    return;
  endif;
  if op = 'N';
    if nHit = 0;
      msg = 'Run SEARCH first.';
      return;
    endif;
    if hPos >= nHit;
      hPos = 0;
      msg = 'No more hits: SL shows the list again.';
      return;
    endif;
    openHit(hPos + 1);
    return;
  endif;
  // the scope: the file or directory of the source being edited
  sc = %trim(scope);
  if sc = '';
    if S.stmf;
      sc = dirName(S.path);
    else;
      sc = %trim(S.lib) + '/' + %trim(S.file);
    endif;
  endif;
  qStr = str;
  qCase = (cs = 'Y');
  qWord = (wd = 'Y');
  if qCase;
    qUp = str;
  else;
    qUp = up(str);
  endif;
  nSR = 0;
  nHit = 0;
  hPos = 0;
  nSrc = 0;
  nRec = 0;
  nErr = 0;
  full = *off;
  t0 = %timestamp();
  qWide = *off;
  if %subst(sc: 1: 1) = '/' or %subst(sc: 1: 1) = '.' or
     %subst(sc: 1: 1) = TILDE;
    // stream files
    // ~ or . alone has no rest
    rest = '';
    if %len(sc) > 1;
      rest = %subst(sc: 2);
    endif;
    if %subst(sc: 1: 1) = TILDE;
      sc = homeDir + rest;
    elseif %subst(sc: 1: 1) = '.';
      if S.stmf;
        sc = dirName(S.path) + rest;
      elseif homeDir <> '';
        sc = homeDir + rest;
      endif;
    endif;
    lk = likeOf(pat: *off);
    busy('Searching ' + sc + '...');
    exec sql declare cf cursor for
      select varchar(path_name, 1024), coalesce(data_size, 0)
        from table(qsys2.ifs_object_statistics(
               start_path_name => :sc,
               subtree_directories => 'YES',
               object_type_list => '*STMF')) x
        where path_name like '%/' concat :lk
        order by path_name;
    exec sql open cf;
    dow not full;
      exec sql fetch cf into :pathU, :sz;
      path = pathU;
      if sqlcode <> 0;
        leave;
      endif;
      if sz > 8000000 or (lk = '%' and not textFile(path));
        iter;
      endif;
      n += 1;
      if %rem(n: 50) = 0;
        busy('Searching ' + sub(path: 1: 60) + '... ' + n2s(nHit) +
             ' hits');
      endif;
      srchStmf(path);
    enddo;
    exec sql close cf;
    qWide = *on;
  else;
    // members: lib/file, file (library list), lib/*ALL
    p = %scan('/': sc);
    if p > 0;
      lib = up(%subst(sc: 1: p - 1));
      fil = up(%subst(sc: p + 1));
    else;
      lib = '*LIBL';
      fil = up(sc);
    endif;
    if lib = '*LIBL' or lib = ' ';
      lib = libOf('*LIBL': fil);
      if lib = ' ';
        msg = 'File ' + %trim(fil) + ' not found in the library list.';
        return;
      endif;
    endif;
    qWide = (fil = '*ALL');
    lk = likeOf(pat: *on);
    busy('Searching ' + %trim(lib) + '/' + %trim(fil) + '...');
    exec sql declare cm cursor for
      select p.system_table_name, p.system_table_member
        from qsys2.syspartitionstat p
        join qsys2.systables t
          on t.system_table_schema = p.system_table_schema
         and t.system_table_name = p.system_table_name
        where p.system_table_schema = :lib
          and (:fil = '*ALL' or p.system_table_name = :fil)
          and t.file_type = 'S'
          and p.system_table_member like :lk
        order by p.system_table_name, p.system_table_member;
    exec sql open cm;
    if sqlcode < 0;
      msg = 'The members of ' + %trim(lib) + '/' + %trim(fil) +
            ' cannot be listed: SQL' + %char(sqlcode) + '.';
      return;
    endif;
    dow not full;
      exec sql fetch cm into :fil, :mbr;
      if sqlcode <> 0;
        leave;
      endif;
      n += 1;
      if %rem(n: 50) = 0;
        busy('Searching ' + %trim(lib) + '/' + %trim(fil) + '(' +
             %trim(mbr) + ')... ' + n2s(nHit) + ' hits');
      endif;
      srchMbr(lib: fil: mbr);
    enddo;
    exec sql close cm;
  endif;
  ms = %diff(%timestamp(): t0: *mseconds) / 1000;
  qTitle = ' ' + QUOTE + qStr + QUOTE + ': ' + n2s(nHit) + ' hit(s) in ' +
           n2s(nSR) + ' of ' + n2s(nSrc) + ' source(s), ' + n2s(nRec) +
           ' records, ' + n2s(ms) + ' ms ';
  if nHit = 0;
    msg = 'Not found in ' + sc + ' (' + n2s(nSrc) + ' sources, ' +
          n2s(nRec) + ' records, ' + n2s(ms) + ' ms).';
    if nErr > 0;
      msg += ' ' + n2s(nErr) + ' could not be read.';
    endif;
    return;
  endif;
  if full;
    qTitle += '(first ' + n2s(nHit) + ') ';
  endif;
  showHits();
end-proc;

// the name of the source of hit k in the list
dcl-proc hitName;
  dcl-pi *n varchar(512);
    k int(10) const;
  end-pi;
  dcl-s s int(10);
  s = hSrc(k);
  if SR(s).stmf;
    return SR(s).path;
  endif;
  if qWide;
    return %trim(SR(s).file) + '/' + %trim(SR(s).mbr);
  endif;
  return %trim(SR(s).mbr);
end-proc;

dcl-proc showHits;
  dcl-s k int(10);
  dcl-s w int(10);
  dcl-s nm varchar(512);
  dcl-s pos varchar(10);
  dcl-s pick int(10);
  dcl-s base int(10);
  if nHit = 0;
    msg = 'There is no search result: SEARCH ''string'' first.';
    return;
  endif;
  // stream files: the path without the common directory
  base = 0;
  if SR(hSrc(1)).stmf;
    base = %scanr('/': SR(hSrc(1)).path);
    for k = 2 to nHit;
      // a shorter path is padded, so it simply does not match
      dow base > 1 and %subst(SR(hSrc(k)).path + blanks(base): 1: base) <>
          %subst(SR(hSrc(1)).path: 1: base);
        base = %scanr('/': SR(hSrc(1)).path: 1: base - 1);
      enddo;
    endfor;
  endif;
  w = 0;
  for k = 1 to nHit;
    nm = hitName(k);
    if base > 0;
      nm = %subst(nm: base + 1);
    endif;
    w = %max(w: %len(nm));
  endfor;
  w = %min(w: 30);
  plClear();
  for k = 1 to nHit;
    nm = hitName(k);
    if base > 0;
      nm = %subst(nm: base + 1);
    endif;
    if %len(nm) > w;
      nm = '..' + %subst(nm: %len(nm) - w + 3);
    endif;
    if SR(hSrc(k)).stmf;
      pos = rjust(n2s(hKey(k)): 7);
    else;
      pos = %editc(%dec(%div(hKey(k): 100): 4: 0): 'X') + '.' +
            %editc(%dec(%rem(hKey(k): 100): 2: 0): 'X');
    endif;
    if k = hPos;
      plAdd(padR(nm: w) + ' ' + pos + '  ' + hTxt(k): k: '': AWHT);
    else;
      plAdd(padR(nm: w) + ' ' + pos + '  ' + hTxt(k): k);
    endif;
  endfor;
  pick = popList(sub(qTitle: 1: %min(cols - 12: 78)): 'Enter=Open  ' +
                 'F1=Help  F12=Close': *on: 'SEEU/SEARCH');
  if pick > 0;
    openHit(pick);
  endif;
end-proc;

// open the source of hit k (in a tab) on the record
dcl-proc openHit;
  dcl-pi *n;
    k int(10) const;
  end-pi;
  dcl-s s int(10);
  s = hSrc(k);
  hPos = k;
  pushJump();
  tabReqOpen(SR(s).stmf: SR(s).lib: SR(s).file: SR(s).mbr: SR(s).path:
             hKey(k): SR(s).stmf: qStr);
  msg = 'Hit ' + n2s(k) + '/' + n2s(nHit) + ': ' + hitName(k) +
        '. F16 = next in this source, SEARCH N = next hit, SL = the list.';
end-proc;
