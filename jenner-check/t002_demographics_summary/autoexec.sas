/* autoexec.sas — bundle setup for t002_demographics_summary
 *
 * The upstream program reads subject-level ADSL through an external
 * `ads` libname. This autoexec assigns `ads` to a local directory and
 * builds a small mock ADSL with the analysis variables the demographics
 * program reads: TRT01PN/TRT01P, FASFL, AGE, AGEGR1, SEX, ETHNIC,
 * HEIGHTBL, WEIGHTBL, BMIBL, BMIGR1. Two treatment arms, 12 subjects.
 */
options obs=100;

libname ads "./ads";

data ads.adsl;
  length usubjid $12 trt01p $24 fasfl $1
         agegr1 $5 sex $3 ethnic $8 bmigr1 $10;
  label age      = "Age (years)"
        heightbl = "Baseline Height (cm)"
        weightbl = "Baseline Weight (kg)"
        bmibl    = "Baseline BMI (kg/m2)";
  input usubjid $ trt01pn trt01p $ fasfl $
        age agegr1 $ sex $ ethnic $
        heightbl weightbl bmibl bmigr1 $;
  datalines;
SUBJ-01 1 Low_dose Y 54 <65 M Han 172 70.5 23.8 18.5-<24
SUBJ-02 1 Low_dose Y 67 >=65 F Han 160 58.0 22.7 18.5-<24
SUBJ-03 1 Low_dose Y 48 <65 M Other 178 82.1 25.9 24-<28
SUBJ-04 1 Low_dose Y 61 <65 F Han 165 71.3 26.2 24-<28
SUBJ-05 1 Low_dose Y 72 >=65 M Han 169 65.0 22.8 18.5-<24
SUBJ-06 1 Low_dose Y 55 <65 F Other 158 49.0 19.6 18.5-<24
SUBJ-07 2 Standard_dose Y 50 <65 M Han 175 88.0 28.7 >=28
SUBJ-08 2 Standard_dose Y 63 <65 F Han 162 60.2 22.9 18.5-<24
SUBJ-09 2 Standard_dose Y 69 >=65 M Han 170 74.5 25.8 24-<28
SUBJ-10 2 Standard_dose Y 45 <65 F Other 168 90.1 31.9 >=28
SUBJ-11 2 Standard_dose Y 58 <65 M Han 174 79.0 26.1 24-<28
SUBJ-12 2 Standard_dose Y 66 >=65 F Han 156 47.5 19.5 18.5-<24
;
run;

%let lib=ads;
%let AnaSet=FASFL;
