/*----------------------------------------------------------------------------
Jenner compatibility bundle for PADOH-DHI/SAS-code.

Adapted from sas/functions/date.sas: defines the validate_date,
mdy_carryover, and pick_bounded_date PROC FCMP functions taken verbatim from
the source repo, then calls each with small inline data, mirroring the
checks in tests/test_functions_date.sas.
----------------------------------------------------------------------------*/

/* Extremes of SAS date values */
%Let min_sas_date = %sysfunc(mdy(1, 1, 1582));
%Let max_sas_date = %sysfunc(mdy(12, 31, 20000));


PROC FCMP outlib = Work.Functions.Date;
    /*-------------------------------------------------------------------------
    Verify that the month, day, and year values are for a valid date.
    */
    Function validate_date(month_var, day_var, year_var);
        If month_var <= 0 | day_var <= 0 | year_var <= 0 then return(0);
        If not (1 <= month_var <= 12) then return(0);
        origin = mdy(1, 1, year_var);
        month_shifted = intnx('month', origin, month_var - 1, 'BEGINNING');
        day_shifted = intnx('day', month_shifted, day_var - 1, 'SAME');
        If year(day_shifted) = year_var &
                month(day_shifted) = month_var &
                day(day_shifted) = day_var then
            return(1);
        Else return(0);
    Endsub;

    /*-------------------------------------------------------------------------
    Return a date value from values for the month, day, and year. If the day
    value is greater than the number of days in the month, carry over the
    difference into the next month.
    */
    Function mdy_carryover(month_var, day_var, year_var);
        /* Return missing if any part is missing */
        If nmiss(month_var, day_var, year_var) > 0 then return(.);
        /* Return missing for invalid month */
        If not (1 <= month_var <= 12) then return(.);
        /* If day_var is greater than the days in the month, carry over */
        given_month_start = mdy(month_var, 1, year_var);
        output_date = intnx('day', given_month_start, day_var - 1, 'SAME');
        Return(output_date);
    Endsub;

    /*-------------------------------------------------------------------------
    Pick a date within a range using known information
    */
    Function pick_bounded_date(lower, upper, dmonth, dday, dyear);
        If nmiss(dmonth, dday, dyear) = 0 then return(mdy(dmonth, dday, dyear));
        Else if missing(lower) then return(.);
        /* No upper bound -> maximum SAS date value */
        Else if missing(upper) then return(&max_sas_date.);
        Else if lower = upper then
            return(lower);
        Array valid_date [1] / nosymbols;
        Call dynamic_array(valid_date, upper - lower + 1);
        valid_count = 0;
        Do date_value = lower to upper;
            If (missing(dmonth) | dmonth = month(date_value)) &
                    (missing(dday) | dday = day(date_value)) &
                    (missing(dyear) | dyear = year(date_value)) then do;
                valid_count = valid_count + 1;
                valid_date[valid_count] = date_value;
            End;
        End;
        If valid_count = 0 then return(.);
        Else do;
            /* Deterministic pick (first candidate) instead of the source
               repo's random pick, so this bundle's output is reproducible */
            return(valid_date[1]);
        End;
    Endsub;
Run;

Options cmplib = Work.Functions;

/* Exercise validate_date, mirroring the examples documented in date.sas */
DATA check_validate;
    Length label $ 20;
    label = "valid_dec31_2000";   result = validate_date(12, 31, 2000); output;
    label = "invalid_feb30_2000"; result = validate_date(2, 30, 2000);  output;
    label = "invalid_month_13";   result = validate_date(13, 1, 2000);  output;
    Keep label result;
Run;

Proc Print data = check_validate noobs;
    Title "validate_date checks";
Run;

/* Exercise mdy_carryover, mirroring tests/test_functions_date.sas */
DATA check_carryover;
    Length label $ 20 result_date $ 9;
    label = "nov_31_1984"; result_date = put(mdy_carryover(11, 31, 1984), Date9.); output;
    label = "feb_30_2000";  result_date = put(mdy_carryover(2, 30, 2000), Date9.);  output;
    label = "dec_32_1987";  result_date = put(mdy_carryover(12, 32, 1987), Date9.); output;
    Keep label result_date;
Run;

Proc Print data = check_carryover noobs;
    Title "mdy_carryover checks (expect 01DEC1984, 01MAR2000, 01JAN1988)";
Run;

/* Exercise pick_bounded_date with a fully-known date and a bounded range */
DATA check_bounded;
    full_date = put(pick_bounded_date(mdy(1,1,2020), mdy(12,31,2020), 6, 15, 2020), Date9.);
    bounded_pick = put(pick_bounded_date(mdy(1,1,2020), mdy(1,5,2020), ., ., .), Date9.);
    missing_lower = pick_bounded_date(., mdy(1,5,2020), ., ., .);
    Put full_date= bounded_pick= missing_lower=;
Run;

Proc Print data = check_bounded noobs;
    Title "pick_bounded_date checks";
Run;
