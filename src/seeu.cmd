/* SEEU - Source Entry Editor Utility                              */
/* CRTCMD CMD(lib/SEEU) PGM(*LIBL/SEEU) SRCFILE(lib/SEEUSRC)         */
/*        SRCMBR(SEEUCMD) HLPPNLGRP(*LIBL/SEEU) HLPID(*CMD)          */
/*        ALLOW(*INTERACT *IPGM *IREXX *IMOD) MAXPOS(2)              */
             CMD        PROMPT('SEEU - Source Entry Editor')
             PARM       KWD(SRCFILE) TYPE(QUALF) DFT(*PRV) +
                          SNGVAL((*PRV)) PROMPT('Source file')
             PARM       KWD(SRCMBR) TYPE(*NAME) LEN(10) DFT(*PRV) +
                          SPCVAL((*PRV)) PROMPT('Source member')
             PARM       KWD(TYPE) TYPE(*NAME) LEN(10) DFT(*SAME) +
                          SPCVAL((*SAME) (*DFT)) PROMPT('Source type')
             PARM       KWD(OPTION) TYPE(*CHAR) LEN(1) RSTD(*YES) +
                          DFT(2) VALUES(2 5) PROMPT('Option')
             PARM       KWD(TEXT) TYPE(*CHAR) LEN(50) DFT(*BLANK) +
                          SPCVAL((*BLANK)) CASE(*MIXED) +
                          PROMPT('Text ''description''')
             PARM       KWD(STMF) TYPE(*PNAME) LEN(512) DFT(*NONE) +
                          SPCVAL((*NONE)) CASE(*MIXED) VARY(*YES) +
                          PROMPT('Stream file')
             PARM       KWD(DSPSIZ) TYPE(*CHAR) LEN(4) RSTD(*YES) +
                          DFT(*DFT) VALUES(*DFT *DS3 *DS4) +
                          PROMPT('Display size')
 QUALF:      QUAL       TYPE(*NAME) LEN(10) MIN(1)
             QUAL       TYPE(*NAME) LEN(10) DFT(*LIBL) +
                          SPCVAL((*LIBL) (*CURLIB)) PROMPT('Library')
