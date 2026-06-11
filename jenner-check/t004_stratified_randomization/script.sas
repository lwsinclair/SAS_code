/* t004_stratified_randomization — adapted from 分层随机化.sas
 *
 * Stratified permuted-block randomization. The program's own logic:
 *   - read enrolled subjects, sort within stratum
 *   - count subjects per stratum (PROC SQL count distinct)
 *   - derive the number of blocks per stratum (ceil(N / block_len))
 *   - run PROC PLAN with a fixed seed per stratum to generate the
 *     permuted blocks (length 4, a 3:1 allocation: positions 1-3 -> arm
 *     0, position 4 -> arm 1)
 *   - merge the block sequence onto the subjects and assign the arm via
 *     a PROC FORMAT lookup
 *
 * Mock raw.ds2 substitutes for the external study libname. The xlsx
 * export at the end of the upstream program is replaced with a PROC FREQ
 * allocation check and a PROC PRINT of the assignment so the result is
 * visible in the listing.
 */

/*sort within stratum*/
data ds2;
	set raw.ds2(where=(^missing(dsid)));
	proc sort;by DSSTA1_U DSID;
run;

/*subjects per stratum*/
proc sql noprint;
	select count(distinct usubjid)  into: totn1 trimmed from ds2 where DSSTA1_U="1";
	select count(distinct usubjid)  into: totn2 trimmed from ds2 where DSSTA1_U="2";
quit;

%put &totn1. &totn2.;

/*experimental vs control 3:1, block length 4*/
%let hierBlk_blk_NO=%sysfunc(ceil(&totn1./4));*blocks in stratum 1;
%let hierBlk_blk_LEN=4;	        *block length;
%let hierBlk_seed=20221113;	    *random seed;

%let hierBlk_blk_NO1=%sysfunc(ceil(&totn2./4));*blocks in stratum 2;
%let hierBlk_seed1=88888888;	    *random seed;

%put &hierBlk_blk_NO. &hierBlk_blk_NO1;

/*stratum 1 permuted blocks*/
proc plan seed=&hierBlk_seed.;
    factors block= &hierBlk_blk_NO.
            length= &hierBlk_blk_LEN. / noprint;
    output out=hierBlk_export00;
quit;

/*stratum 2 permuted blocks*/
proc plan seed=&hierBlk_seed1.;
    factors block= &hierBlk_blk_NO1.
            length= &hierBlk_blk_LEN. / noprint;
    output out=hierBlk_export01;
quit;

data dummydata;
	set hierBlk_export00(obs= &totn1.) hierBlk_export01(obs= &totn2.);
run;

proc format;
	value arm
	0="Experimental"
	1="Control"
	;
quit;

data final(rename=(dsid=randid));
	merge ds2 dummydata;
	if length<=3 then group=0;
	else if length=4 then group=1;
	arm = put(group, arm.);
	keep DSID DSSTA1_U arm;
run;

title "Stratified Permuted-Block Randomization (3:1, block length 4)";
title2 "Allocation by treatment arm and stratum";
proc freq data=final;
	tables DSSTA1_U*arm / nopercent norow nocol;
run;

title2 "Subject-level assignment";
proc print data=final noobs label;
	var randid DSSTA1_U arm;
	label randid="Randomization ID" DSSTA1_U="Stratum" arm="Treatment Arm";
run;
title;
