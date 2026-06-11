/* autoexec.sas — bundle setup for t003_km_survival_cox
 *
 * The upstream program reads ADSL and the time-to-event ADaM (ADTTE)
 * through an external `ads` libname. This autoexec assigns `ads` to a
 * local directory and builds a small mock ADSL plus an ADTTE with the
 * PFS parameter the program analyses: USUBJID, TRT01PN/TRT01P, FASFL,
 * PARAMCD, AVAL (time, months), CNSR (0 = event, 1 = censored).
 * Two arms, 24 subjects, a realistic PFS separation between arms.
 */
options obs=100;

libname ads "./ads";

data ads.adsl;
  length usubjid $12 trt01p $16 fasfl $1;
  input usubjid $ trt01pn trt01p $ fasfl $;
  datalines;
SUBJ-01 1 Experimental Y
SUBJ-02 1 Experimental Y
SUBJ-03 1 Experimental Y
SUBJ-04 1 Experimental Y
SUBJ-05 1 Experimental Y
SUBJ-06 1 Experimental Y
SUBJ-07 1 Experimental Y
SUBJ-08 1 Experimental Y
SUBJ-09 1 Experimental Y
SUBJ-10 1 Experimental Y
SUBJ-11 1 Experimental Y
SUBJ-12 1 Experimental Y
SUBJ-13 2 Control Y
SUBJ-14 2 Control Y
SUBJ-15 2 Control Y
SUBJ-16 2 Control Y
SUBJ-17 2 Control Y
SUBJ-18 2 Control Y
SUBJ-19 2 Control Y
SUBJ-20 2 Control Y
SUBJ-21 2 Control Y
SUBJ-22 2 Control Y
SUBJ-23 2 Control Y
SUBJ-24 2 Control Y
;
run;

data ads.adtte;
  length usubjid $12 trt01p $16 fasfl $1 paramcd $8;
  input usubjid $ trt01pn trt01p $ fasfl $ paramcd $ aval cnsr;
  datalines;
SUBJ-01 1 Experimental Y PFS 18.5 0
SUBJ-02 1 Experimental Y PFS 24.1 1
SUBJ-03 1 Experimental Y PFS 30.2 0
SUBJ-04 1 Experimental Y PFS 42.0 1
SUBJ-05 1 Experimental Y PFS 15.3 0
SUBJ-06 1 Experimental Y PFS 36.7 0
SUBJ-07 1 Experimental Y PFS 48.0 1
SUBJ-08 1 Experimental Y PFS 27.5 0
SUBJ-09 1 Experimental Y PFS 39.4 1
SUBJ-10 1 Experimental Y PFS 21.8 0
SUBJ-11 1 Experimental Y PFS 33.1 0
SUBJ-12 1 Experimental Y PFS 45.6 1
SUBJ-13 2 Control Y PFS 8.2 0
SUBJ-14 2 Control Y PFS 12.5 0
SUBJ-15 2 Control Y PFS 6.1 0
SUBJ-16 2 Control Y PFS 19.0 1
SUBJ-17 2 Control Y PFS 10.4 0
SUBJ-18 2 Control Y PFS 14.7 0
SUBJ-19 2 Control Y PFS 22.3 1
SUBJ-20 2 Control Y PFS 5.5 0
SUBJ-21 2 Control Y PFS 16.8 0
SUBJ-22 2 Control Y PFS 9.9 0
SUBJ-23 2 Control Y PFS 27.0 1
SUBJ-24 2 Control Y PFS 11.2 0
;
run;

%let lib=ads;
%let AnaSet=FASFL;
