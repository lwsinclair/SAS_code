/* autoexec.sas — bundle setup for t001_ae_two_level_count
 *
 * The upstream program reads ADaM datasets through an external `ads`
 * libname that points at a study data area not part of the repo. This
 * autoexec assigns `ads` to WORK and builds small mock ADSL (subject
 * level) and ADAE (adverse events) datasets with the same column shape
 * and types the program reads: TRT01AN/TRT01A, SAFFL, USUBJID, AESOC,
 * AEDECOD, TRTEMFL. The treatment-emergent AE counting logic downstream
 * runs unchanged against this sample.
 */
options obs=100;

libname ads "./ads";

/* ADSL — safety population, two active treatment arms (TRT01AN 1 and 2) */
data ads.adsl;
  length usubjid $12 trt01a $24 saffl $1;
  input usubjid $ trt01an trt01a $ saffl $;
  datalines;
SUBJ-001 1 Low_starting_dose Y
SUBJ-002 1 Low_starting_dose Y
SUBJ-003 1 Low_starting_dose Y
SUBJ-004 1 Low_starting_dose Y
SUBJ-005 1 Low_starting_dose Y
SUBJ-006 1 Low_starting_dose Y
SUBJ-007 2 Standard_starting_dose Y
SUBJ-008 2 Standard_starting_dose Y
SUBJ-009 2 Standard_starting_dose Y
SUBJ-010 2 Standard_starting_dose Y
SUBJ-011 2 Standard_starting_dose Y
SUBJ-012 2 Standard_starting_dose Y
SUBJ-013 2 Standard_starting_dose Y
SUBJ-014 2 Standard_starting_dose Y
;
run;

/* ADAE — adverse events, one row per event, treatment-emergent flag,
 * MedDRA SOC (AESOC) and preferred term (AEDECOD). */
data ads.adae;
  length usubjid $12 trt01a $24 saffl $1 trtemfl $1 aesoc $60 aedecod $60;
  input usubjid $ trt01an trt01a $ saffl $ trtemfl $ aesoc $ aedecod $;
  datalines;
SUBJ-001 1 Low_starting_dose Y Y Gastrointestinal_disorders Nausea
SUBJ-001 1 Low_starting_dose Y Y Gastrointestinal_disorders Diarrhoea
SUBJ-002 1 Low_starting_dose Y Y Nervous_system_disorders Headache
SUBJ-003 1 Low_starting_dose Y Y Gastrointestinal_disorders Nausea
SUBJ-003 1 Low_starting_dose Y Y General_disorders Fatigue
SUBJ-004 1 Low_starting_dose Y N Investigations Weight_decreased
SUBJ-005 1 Low_starting_dose Y Y Nervous_system_disorders Dizziness
SUBJ-007 2 Standard_starting_dose Y Y Gastrointestinal_disorders Nausea
SUBJ-007 2 Standard_starting_dose Y Y Gastrointestinal_disorders Vomiting
SUBJ-008 2 Standard_starting_dose Y Y Nervous_system_disorders Headache
SUBJ-009 2 Standard_starting_dose Y Y General_disorders Fatigue
SUBJ-009 2 Standard_starting_dose Y Y General_disorders Pyrexia
SUBJ-010 2 Standard_starting_dose Y Y Gastrointestinal_disorders Diarrhoea
SUBJ-011 2 Standard_starting_dose Y Y Nervous_system_disorders Dizziness
SUBJ-012 2 Standard_starting_dose Y Y Investigations Weight_decreased
SUBJ-013 2 Standard_starting_dose Y Y Gastrointestinal_disorders Nausea
;
run;
