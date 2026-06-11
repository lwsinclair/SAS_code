/* t001_ae_two_level_count — adapted from 两个层级计数表.sas (t-14-3-1-2)
 *
 * A two-level (SOC -> Preferred Term) treatment-emergent adverse event
 * incidence table. The body below is the program's own analysis logic:
 *   - derive BigN per treatment column with PROC FREQ
 *   - screen treatment-emergent AEs, append a "Total" column
 *   - count distinct subjects per SOC (level 1) and per SOC*PT (level 2)
 *     with PROC SQL
 *   - PROC TRANSPOSE to one column per treatment arm
 *   - format each cell as "n (pct)" via the %trtloop macro
 *   - PROC IML solves a 2x2 system for the REPORT column widths
 *   - PROC REPORT renders the listing
 *
 * The external setup-library calls (%Mstrtrtf3, %footloop, %compare_tfl,
 * the tabdat output library and the &line/&line2 style tokens) have been
 * replaced with a direct PROC REPORT so the table renders standalone.
 */

%let lib=ads;
%let AnaSet=SAFFL;
%let adam=adae;

%if &AnaSet.=SAFFL %then %do;
	%let trtvar=trt01a;
%end;

proc sql noprint;
	select max(&TrtVar.N)+1 into :trtmax separated by ''
	from &lib..adsl;
quit;
%put &trtmax.;


* output dataset;
data adsl;
	set &lib..adsl(where=(&AnaSet.="Y")) end=last;
	if last then call symputx('total', _N_);
	output;
	&trtVar="Total";
	&trtVar.N=&trtmax.;
	output;
run;


* calculate BigN;
proc freq data=adsl noprint;
	table &trtVar.N / out=BigN(rename=(count=bigN) drop=percent);
run;

data _null_;
	set BigN;
    call symputx('N'||strip(put(_N_, best.)), bigN);
run;
%put &N1 &N2 &N3;



data screen_&adam.;
	set &lib..&adam.(where=(&AnaSet.="Y"));
	if TRTEMFL="Y";
	if aesoc='' then aesoc='Uncoded_SOC';
	if aedecod='' then aedecod='Uncoded_PT';
	keep usubjid &trtvar.N aesoc aedecod;
	proc sort;
	by &trtvar.N aesoc;
run;


*---output for treatment---;
data output_&adam.;
	set screen_&adam.;
	output;
	&trtvar.N=&trtmax.;
	&trtvar="Total";
	output;
run;


*level 1;
proc sql noprint;
	create table level_1 as
	select &trtvar.N, aesoc, count(distinct usubjid) as N
	from output_&adam.
	group by &trtvar.N, aesoc
	;
quit;
data level1ord;
	set level_1;
	if &trtvar.N=&trtmax.;
	proc sort;
	by N aesoc;
run;
data level1ord;
	set level1ord;
	ord=_N_;
run;


*level 2;
proc sql noprint;
	create table level_2 as
	select &trtvar.N, aesoc, aedecod, count(distinct usubjid) as N
	from output_&adam.
	group by &trtvar.N, aesoc, aedecod
	;
quit;

data level2ord;
	set level_2;
	if &trtvar.N=&trtmax.;
	proc sort;
	by N aedecod;
run;
data level2ord;
	set level2ord;
	ord=_N_;
run;


data all;
	set level_1 level_2;
	proc sort;
	by aesoc aedecod &trtvar.N;
run;

proc transpose data=all prefix=N out=trans_all(drop=_:);
	by aesoc aedecod;
	var N;
	id &trtvar.N;
run;


data trans_all;
	length t1 aesoc aedecod $200 N1-N&trtmax. 8;
	set trans_all;
	if not missing(aesoc) then do;
		t1=strip(aesoc);
	end;
	if not missing(aedecod) then do;
		t1="    "||strip(aedecod);
	end;
run;


proc sql noprint;
	create table trans_all2 as
	select a.*
	, coalesce(b.ord, 999999) as level1ord
	, coalesce(c.ord, 999999) as level2ord
	from trans_all as a
		left join level1ord as b on a.aesoc=b.aesoc
		left join level2ord as c on a.aesoc=c.aesoc and a.aedecod=c.aedecod
		order by level1ord desc, level2ord desc
	;
quit;


data trans_all3;
	set trans_all2;
	array numvar {&trtmax.} n1-n&trtmax.;
	do _z=1 to dim(numvar);
		if numvar[_z]=. then numvar[_z]=0;
	end;
	drop _z;
run;


data final;
	length t1 c1-c%eval(&trtmax.) $200;
	set trans_all3;
	%macro trtloop;
	%do i=1 %to &trtmax.;
		c&i=strip(put(n&i,best.))||" ("||strip(put(100*n&i/&&N&i., 8.1))||")";
	%end;
	%mend;
	%trtloop;
	array charvar {&trtmax.} c1-c&trtmax.;
	do _z=1 to dim(charvar);
		if charvar[_z]='0 (0.0)' then charvar[_z]='0';
	end;
	drop _z;
	keep t1 c1-c&trtmax. level1ord level2ord;
run;


proc contents data=final out=column_var noprint;
run;
data _null_;
	set column_var end=last;
	retain _col 0 _tn 0;
	if prxmatch("/\bT\d|\bC\d/i", strip(name)) then _col+1;
	if prxmatch("/\bT\d/i", strip(name)) then _tn+1;
	if last then do;
		call symputx("column", _col);
		call symputx("Tn", _tn);
	end;
run;
%put &column.;
%put &Tn.;


/*x1 + 3x2=100;*/
/*x1 - 2x2=0;*/

proc iml;
	a = {1  3,
	     1  -2};
	b = {100, 0};
	x = inv(a) * b;
	x = solve(a, b);
	create width from x[colname={'X'}];
	append from x;
quit;

data _null_;
	set width;
	call symputx('width'||strip(put(_N_,best.)), X);
run;

data width;
	do i=1 to &column.;
		if i<=&Tn. then do;
			width = &width1.;
			just='l';
			output;
		end;
		else do;
			width = &width2.;
			just='c';
			output;
		end;
	end;
run;

proc sql noprint;
	select width into :width_list separated by '|'
	from width;
	select just into :just_list separated by '|'
	from width;
quit;
%put &width_list.;
%put &just_list.;


proc sort data=final;
	by level1ord level2ord;
run;

title "Treatment-Emergent Adverse Events by SOC and Preferred Term";
title2 "Safety Population";

proc report data=final missing nowd headline headskip split='~';
	column t1 c1 c2 c3;
	define t1 / display "System Organ Class~    Preferred Term"
		style(column)=[cellwidth=&width1.%];
	define c1 / display "Low starting dose~N=&N1~n (%)" center
		style(column)=[cellwidth=&width2.%];
	define c2 / display "Standard starting dose~N=&N2~n (%)" center
		style(column)=[cellwidth=&width2.%];
	define c3 / display "Total~N=&N3~n (%)" center
		style(column)=[cellwidth=&width2.%];
run;
title;
