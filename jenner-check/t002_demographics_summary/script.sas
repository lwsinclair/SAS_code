/* t002_demographics_summary — adapted from 人口学.sas (t-14-1-2-1)
 *
 * A subject-level demographics & baseline characteristics summary table.
 * Continuous variables (age, height, weight, BMI) are summarised with
 * PROC MEANS into n(missing) / mean(sd) / median / Q1,Q3 / min,max rows;
 * categorical variables (age group, sex, ethnicity, BMI group) are
 * summarised as n(%). This is the program's own logic:
 *   - PROC FORMAT / INVALUE for the ordering and category labels
 *   - the %subject_level_means macro: PROC MEANS by arm, dynamic decimal
 *     rounding via putn(round(...), cats(8,'.',raw)), PROC TRANSPOSE
 *   - the %CountByCatVar macro: PROC SQL counts + PROC TRANSPOSE
 *   - PROC IML solving a 2x2 system for the REPORT column widths
 *   - PROC REPORT renders the listing
 *
 * The external setup-library calls and output libraries have been
 * replaced with a direct PROC REPORT so the table renders standalone.
 * Where the program used "array x _numeric_/_char_; do over x;" to zero
 * missing cells, an explicit numbered array + do-loop is used instead.
 */

%let trtvar=trt01p;

proc format;
	value ordc
	1='Age (years)'
	2='Age group'
	3='Sex'
	4='Ethnicity'
	5='Weight (kg)'
	6='Height (cm)'
	7='BMI (kg/m2)'
	8='BMI group n(%)'
	;
	value seqc
	1='n (missing)'
	2='Mean (SD)'
	3='Median'
	4='Q1, Q3'
	5='Min, Max'
	;
	invalue seq
	'<65'=1
	'>=65'=2
	'M'=1
	'F'=2
	'Han'=1
	'Other'=2
	"<18.5"=1
	"18.5-<24"=2
	"24-<28"=3
	">=28"=4
	;
	value seq2c
	1='<65'
	2='>=65'
	;
	value seq3c
	1='Male'
	2='Female'
	;
	value seq4c
	1='Han'
	2='Other'
	;
	value seq8c
	1= "<18.5"
	2= "18.5-<24"
	3= "24-<28"
	4= ">=28"
	;
quit;


proc sql noprint;
	select max(&TrtVar.N)+1 into :trtmax separated by ''
	from &lib..adsl;
quit;
%put &trtmax.;


data adsl;
	set &lib..adsl(in=a where=(&AnaSet.="Y")) end=last;
	if last then call symputx('total', _N_);
	output;
	&trtVar.N=&trtmax.;
	&trtVar="Total";
	output;
run;


* calculate BigN;
proc freq data=adsl noprint;
	table &trtVar.N*&trtVar. / out=BigN(rename=(count=BigN) drop=percent);
run;
data _null_;
	set BigN;
    call symputx('N'||strip(put(_N_, best.)), BigN);
run;
%put &N1 &N2 &N3;


*design the dummy matrix dataset;
data matrix;
	do &trtVar.N=1 to &trtmax.;
		do ord=1 to 8;
			if ord in (1 5 6 7) then do;
				do seq=1 to 5;
					output;
				end;
			end;
			else if ord in (2 3 4 )  then do;
				do seq=1 to 2;
					output;
				end;
			end;
			else if ord in (8 )  then do;
				do seq=1 to 4;
					output;
				end;
			end;
		end;
	end;
run;
data matrix;
	merge matrix bigN;
	by &trtVar.N;
	proc sort;
	by ord seq;
run;
proc transpose data=matrix out=dummy(drop=_name_ _label_) prefix=BigN;
	by ord seq;
	id &trtVar.N;
run;


proc sort data=adsl; by usubjid &trtVar.N &trtVar.; run;
proc transpose data=adsl out=adsl_param(rename=(_name_=paramcd col1=base));
	by usubjid &trtVar.N &trtVar.;
	var AGE HEIGHTBL WEIGHTBL BMIBL;
run;
data adsl_param;
	length param $40;
	set adsl_param;
	if upcase(paramcd)="AGE"      then do; paramn=1; param="Age (years)";    end;
	if upcase(paramcd)="WEIGHTBL" then do; paramn=5; param="Weight (kg)";    end;
	if upcase(paramcd)="HEIGHTBL" then do; paramn=6; param="Height (cm)";    end;
	if upcase(paramcd)="BMIBL"    then do; paramn=7; param="BMI (kg/m2)";    end;
run;


%macro subject_level_means(dsin=, dsout=, screen=, var=, ord=);

data BDS;
	set &dsin.;
	where &screen.;
	dec=lengthn(scan(strip(put(&var.,best.)),2,'.'));
	keep usubjid &trtVar.N &trtVar. paramn param &var. dec;
	proc sort;
	by &trtVar.N &trtVar. paramn param;
run;

proc sql noprint;
	create table max_dec as
	select paramn, param, max(dec) as maxx
	from BDS
	group by paramn, param;
quit;

proc sql noprint;
	create table dec123 as
	select paramn, param, maxx, min(maxx,3) as raw0 , min(maxx+1,3) as raw1, min(maxx+2,3) as raw2
	from max_dec
	order by paramn, param;
quit;

proc means data=BDS noprint;
	by &trtVar.N &trtVar. paramn param;
	var &var.;
	output out=stat_&var.(drop= _type_ _freq_) n=n nmiss=nmiss mean=mean std=std q1=q1 q3=q3 median=median min=min max=max;
run;
proc sort data=stat_&var.;
	by paramn param ;
run;

data stat_&var.;
	merge stat_&var. dec123;
	by paramn;
	proc sort;
	by &trtVar.N;
run;

data stat_&var.;
	merge stat_&var.(in=a) BigN;
	by &trtVar.N;
	if a;
run;

data stat_&var.;
	length row1-row5 $100;
	set stat_&var.;
	row1=strip(put(n,best.))||" ("||strip(put(BigN-n,best.))||")";
	if cmiss(mean,std)=0 then row2=strip(putn(round(mean,10**((-1)*raw1)), cats(8,'.',raw1)))||" ("||strip(putn(round(std,10**((-1)*raw2)),cats(8,'.',raw2)))||")";
	else if mean^=. and std=. then row2=strip(putn(round(mean,10**((-1)*raw1)), cats(8,'.',raw1)))||" (-)";
	else if cmiss(mean,std)=2 then row2="-";
	if median ne . then row3=strip(putn(round(median,10**((-1)*raw1)),cats(8,'.',raw1)));
	else row3="-";
	if cmiss(Q1,Q3)=0 then row4=strip(putn(round(Q1,10**((-1)*raw0)), cats(8,'.',raw0)))||", "||strip(putn(round(q3,10**((-1)*raw0)), cats(8,'.',raw0)));
	else row4="-";
	if min^=. then row5=strip(putn(round(min,10**((-1)*raw0)), cats(8,'.',raw0)))||", "||strip(putn(round(max,10**((-1)*raw0)), cats(8,'.',raw0)));
	else if min=. then row5="-";
	proc sort;
	by paramn param;
run;

proc transpose data=stat_&var. out=trans_&var. prefix=c;
	by paramn param;
	var row1-row5;
	id &trtVar.N;
run;

data &dsout.;
	length ord seq 8 c1-c&trtmax. $200;
	set trans_&var.;
	ord=paramn;
	seq=input(substr(_name_,4,1),best.);
	keep ord seq c1-c&trtmax.;
run;

%mend;
%subject_level_means(dsin=adsl_param, dsout=trans_base, screen=%str(not missing(usubjid)), var=base);


%macro CountByCatVar(CATVAR=, ORD=);
proc sql noprint;
	create table seq&ord. as
	select &TrtVar.N,&ord. as ord, input(&CATVAR., seq.) as seq, count(usubjid) as n
	from adsl where &CATVAR. is not missing
	group by &TrtVar.N, &CATVAR.
	order by ord,seq,&TrtVar.N
	;
quit;
proc transpose data=seq&ord out=trans_seq&ord(drop=_name_ ) prefix=n;
	by ord seq;
	var n;
	id &TrtVar.N;
run;
%mend;
%CountByCatVar(CATVAR=AGEGR1,ORD=2);
%CountByCatVar(CATVAR=SEX,ORD=3);
%CountByCatVar(CATVAR=ETHNIC,ORD=4);
%CountByCatVar(CATVAR=BMIGR1,ORD=8);


data all_trans;
	set trans_base trans_seq2 trans_seq3 trans_seq4 trans_seq8;
	proc sort;
	by ord seq ;
run;

data all_merge;
	merge dummy all_trans;
	by ord seq;
	array numvar {&trtmax.} n1-n&trtmax.;
	do _z=1 to dim(numvar);
		if numvar[_z]=. then numvar[_z]=0;
	end;
	drop _z;
run;

data final;
	length ord seq 8 t1 t2 c1-c&trtmax. $200;
	set all_merge;
	t1=put(ord,ordc.);
	if ord in(1 5 6 7) then do;
		t2=put(seq,seqc.);
	end;
	else do;
		if ord=2 then t2=strip(put(seq,seq2c.));
		if ord=3 then t2=strip(put(seq,seq3c.));
		if ord=4 then t2=strip(put(seq,seq4c.));
		if ord=8 then t2=strip(put(seq,seq8c.));
	end;
	%macro trtloop;
	%do i=1 %to &trtmax.;
		c&i=strip(put(n&i,best.))||" ("||strip(put(100*n&i/BigN&i., 8.1))||")";
	%end;
	%mend;
	if ord in (2 3 4 8 ) then do;
		%trtloop;
	end;
	array charvar {&trtmax.} c1-c&trtmax.;
	do _z=1 to dim(charvar);
		if charvar[_z]='0 (0.0)' then charvar[_z]='0';
	end;
	drop _z;
	if ord in (1 5 6 7) then do;
		if seq=4 then delete;
	end;
	proc sort;
	by ord seq;
run;
data final;
	set final;
	by ord seq;
	if not first.ord then call missing(t1);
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

/*
2x1 + 3x2=100
x1  - 2x2 =0
*/

proc iml;
	b = {2 3,
	     1 -2};
	y = {100, 0};
	x = inv(b) * y;
	x = solve(b, y);
	create width from x[colname={'X'}];
	append from x;
quit;

data _null_;
	set width;
	call symputx('width'||strip(put(_N_,best.)), floor(X));
run;
%put &width1.;
%put &width2.;


title "Demographics and Baseline Characteristics";
title2 "Full Analysis Set";

proc report data=final missing nowd headline headskip split='~';
	column t1 t2 c1 c2 c3;
	define t1 / order order=data "Characteristic" style(column)=[cellwidth=%eval(&width1.+1)%];
	define t2 / display "~@w" style(column)=[cellwidth=&width1.%];
	define c1 / display "Low dose~N=&N1~n (%)" center style(column)=[cellwidth=&width2.%];
	define c2 / display "Standard dose~N=&N2~n (%)" center style(column)=[cellwidth=&width2.%];
	define c3 / display "Total~N=&N3~n (%)" center style(column)=[cellwidth=&width2.%];
run;
title;
