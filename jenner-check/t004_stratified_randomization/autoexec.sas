/* autoexec.sas — bundle setup for t004_stratified_randomization
 *
 * The upstream program reads a subject enrolment dataset through an
 * external `raw` libname (raw.ds2). This autoexec assigns `raw` to a
 * local directory and builds a small mock ds2 with the columns the
 * randomization reads: USUBJID, DSID (the to-be-randomized id), and
 * DSSTA1_U (the stratification factor, "1" or "2"). 16 subjects across
 * two strata.
 */
options obs=100;

libname raw "./raw";

data raw.ds2;
  length usubjid $12 dsid $6 dssta1_u $1;
  input usubjid $ dsid $ dssta1_u $;
  datalines;
SUBJ-001 R0001 1
SUBJ-002 R0002 1
SUBJ-003 R0003 1
SUBJ-004 R0004 1
SUBJ-005 R0005 1
SUBJ-006 R0006 1
SUBJ-007 R0007 1
SUBJ-008 R0008 1
SUBJ-009 R0009 2
SUBJ-010 R0010 2
SUBJ-011 R0011 2
SUBJ-012 R0012 2
SUBJ-013 R0013 2
SUBJ-014 R0014 2
SUBJ-015 R0015 2
SUBJ-016 R0016 2
;
run;
