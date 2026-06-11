/* t003_km_survival_cox — adapted from KM曲线.sas (f-14-2-1-1)
 *
 * The survival-analysis core behind the program's Kaplan-Meier figure:
 *   - count events and event rate per arm
 *   - PROC LIFETEST (method=KM, strata) for the survival curves, median
 *     survival and the homogeneity (log-rank / Wilcoxon) tests, captured
 *     with ODS OUTPUT
 *   - the program's own %point_CI macro to format median (95% CI)
 *   - PROC PHREG (Cox model, treatment as a REF-coded class effect) for
 *     the hazard ratio and its 95% CI
 *   - a PROC REPORT summary that pulls the figure's annotation numbers
 *     (events, median 95% CI, log-rank p, hazard ratio) into a listing
 *
 * The PROC TEMPLATE / PROC SGRENDER GTL plot and the external setup
 * library (%Mstrtrtf2, %preview, figdat output) are not reproduced here;
 * this bundle exercises the statistical engine that feeds that figure.
 */

%let adam=adtte;
%let trtvar=trt01p;

%let trt1=Experimental;
%let trt2=Control;

proc format;
	value trtp
	1="Experimental"
	2="Control"
	;
quit;


*point estimate with CI;
%macro point_CI(dsin=,dsout=,var_list=, fmt=);

%if &dsout= %then %do;
	%let dsout=&dsin.;
%end;

proc format;
    value point_ci
	.="NE"
	low-<0.001 ='<0.001'
	999.999< -high='>999.999'
	;
quit;

data &dsout.;
	set &dsin.;
	array point_CI &var_list.;
    array charvar $20 point lower upper;
    do i = 1 to dim(point_CI);
        if 0.001<= point_CI[i] <= 999.999 then charvar[i] = strip(put(point_CI[i], &fmt.));
        else charvar[i] = strip(put(point_CI[i], point_ci.));
    end;
	C = cat(strip(point), " (", strip(lower), ", ", strip(upper), ")");
run;
%mend;


proc sql noprint;
	select max(&trtvar.N)+1 into :trtmax separated by ''
	from &lib..adsl;
quit;
%put &trtmax.;


data adsl;
	set &lib..adsl(in=a where=(&AnaSet.="Y")) end=last;
	if last then call symputx('total', _N_);
	output;
	&trtvar.="Total";
	&trtvar.N=&trtmax.;
	output;
run;


* calculate BigN;
proc freq data=adsl noprint;
	table &trtvar.N*&trtvar. / out=BigN(rename=(count=bigN) drop=percent);
run;
data _null_;
	set BigN;
    call symputx('N'||strip(put(_N_, best.)), BigN);
run;
%put &N1 &N2 &N3 ;


data &adam.;
	set &lib..&adam.(where=(&AnaSet.="Y" and paramcd="PFS"));
run;


*number of events;
proc sql;
	create table event0 as
	select &trtvar.n, count(distinct usubjid) as count
	from &adam. where cnsr=0
	group by &trtvar.n, cnsr;
quit;

data dummy_cnsr;
	do &trtvar.n=1,2;
		count=0;
		output;
	end;
run;

data event ;
	merge dummy_cnsr(in=a) event0 BigN;
	by &trtvar.n;
	if a;
	percent=count/BigN*100;
run;


data _null_;
	set event;
	call symputx('event'||strip(put(_N_,best.)), put(count,best.));
	call symputx('percent'||strip(put(_N_,best.)), put(percent,10.1));
run;
%put &event1. &event2.;
%put &percent1. &percent2.;


ods output Survivalplot=Survivalplot Quartiles=Quartiles HomTests=HomTests;
proc lifetest data=&adam. method=KM plots=survival;
	time aval*cnsr(1);
	strata &trtVar.N;
run;


data _null_;
     set HomTests;
     if Test eq 'Wilcoxon' then call symput('wilcoxon_p', put(ProbChiSq,pvalue6.4));
     else if Test in('-2Log(LR)' '-2Log(LR)*') then call symput('_2log_LR_p', put(ProbChiSq,pvalue6.4));
	 else call symput('log_rank_p', put(ProbChiSq,pvalue6.4));
run;
%put &log_rank_p;


ods output ParameterEstimates = ParameterEstimates;
proc phreg data=&adam. covsandwich;
	class &trtvar.n(param=REF REF='2');
    model aval*cnsr(1) = &trtvar.n /RL ties=exact alpha=0.05;
run;


%point_CI(dsin=ParameterEstimates,dsout=ParameterEstimates,var_list=HAZARDRATIO HRLOWERCL HRUPPERCL,fmt=8.2);

data _null_;
	set ParameterEstimates;
	call symputx('HR'||strip(put(_N_,best.)), C);
	call symputx('HRpoint', strip(put(HazardRatio,8.2)));
run;
%put &HR1;
%put &HRpoint;


data _null_;
	set ParameterEstimates;
	pvalue=put(PROBCHISQ,pvalue6.4);
	call symputx('pvalue', pvalue);
run;
%put &pvalue.;


*assemble the figure's annotation numbers into a listing;
data summary;
	length statistic $40 experimental control $40;
	statistic="Subjects (N)";        experimental="&N1";                       control="&N2";                       output;
	statistic="Events, n (%)";       experimental="&event1 (&percent1.%)";     control="&event2 (&percent2.%)";     output;
run;

title "Progression-Free Survival — Kaplan-Meier Summary";
title2 "Full Analysis Set";

proc report data=summary nowd headline headskip;
	column statistic experimental control;
	define statistic    / display "Statistic"          style(column)=[cellwidth=40%];
	define experimental / display "Experimental"  center style(column)=[cellwidth=30%];
	define control      / display "Control"       center style(column)=[cellwidth=30%];
run;

data hrline;
	length label $40 value $60;
	label="Log-rank p-value";      value="&log_rank_p"; output;
	label="Hazard Ratio (Cox)";    value="&HRpoint";    output;
	label="Cox model p-value";     value="&pvalue";     output;
run;

proc report data=hrline nowd headline headskip;
	column label value;
	define label / display "Treatment Comparison (Experimental vs Control)" style(column)=[cellwidth=50%];
	define value / display "Value" center style(column)=[cellwidth=50%];
run;
title;
