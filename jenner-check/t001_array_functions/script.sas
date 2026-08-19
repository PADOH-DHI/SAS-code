/*----------------------------------------------------------------------------
Jenner compatibility bundle for PADOH-DHI/SAS-code.

This script is adapted from sas/functions/array.sas: it defines the same
PROC FCMP array-processing package (identicaln, identicalc, reducen, reducec)
taken verbatim from the source repo, then calls each routine with small
inline data, mirroring the checks in tests/test_functions_array.sas.
----------------------------------------------------------------------------*/

/* Calls a function with two arguments and stores the result */
%MACRO call_binary_function;
    /* Remove any punctuation or spaces from the function name */
    %Let function_ = %sysfunc(compress(&function., , PS));
    /* Remove quotation marks around character value arguments */
    %Let a = %sysfunc(dequote(&a.));
    %Let b = %sysfunc(dequote(&b.));
    %Let result = %sysfunc(&function_.(&&a., &&b.));
%Mend call_binary_function;


PROC FCMP outlib = Work.Functions.Utility;
    /*------------------------------------------------------------------------
    Check if all numeric values in an array are equal.
    */
    Function identicaln(num_array[*]);
        If dim(num_array) > 1 then do i = 2 to dim(num_array);
            If num_array{i} ^= num_array{1} then return(0);
        End;
        Return(1);
    Endsub;

    /*------------------------------------------------------------------------
    Check if all character values in an array are equal.
    */
    Function identicalc(char_array[*] $);
        If dim(char_array) > 1 then do i = 2 to dim(char_array);
            If char_array{i} ^= char_array{1} then return(0);
        End;
        Return(1);
    Endsub;

    /*------------------------------------------------------------------------
    Collapse a numeric array to a single value by cumulatively applying a
    binary function to its values, from left to right.
    */
    Function reducen(function $, narray[*]);
        Length result 8;
        If dim(narray) = 0 then return(.);
        If dim(narray) = 1 then return(narray[1]);
        result = narray[1];
        Do i = 2 to dim(narray);
            a = result;
            b = narray[i];
            rc = run_macro('call_binary_function', function, a, b, result);
        End;
        Return(result);
    Endsub;

    /*------------------------------------------------------------------------
    Collapse a character array to a single value by cumulatively applying a
    binary function to its values, from left to right.
    */
    Function reducec(function $, carray[*] $) $ 2048;
        Length result $ 2048;
        If dim(carray) = 0 then return('');
        If dim(carray) = 1 then return(carray[1]);
        result = carray[1];
        Do i = 2 to dim(carray);
            a = result;
            b = carray[i];
            rc = run_macro('call_binary_function', function, a, b, result);
        End;
        Return(result);
    Endsub;
Run;

Options cmplib = Work.Functions;

/* Exercise identicaln / identicalc, mirroring tests/test_functions_array.sas */
DATA check_identical;
    Length label $ 12;
    Array all_same_n [3] (7 7 7);
    Array not_same_n [3] (7 7 9);
    Array all_same_c [3] $ ("dog" "dog" "dog");
    Array not_same_c [3] $ ("dog" "cat" "dog");

    label = "numeric_eq";  result = identicaln(all_same_n);  output;
    label = "numeric_neq"; result = identicaln(not_same_n);  output;
    label = "char_eq";     result = identicalc(all_same_c);  output;
    label = "char_neq";    result = identicalc(not_same_c);  output;
    Keep label result;
Run;

Proc Print data = check_identical noobs;
    Title "identicaln / identicalc checks";
Run;

/* Exercise reducen / reducec, mirroring tests/test_functions_array.sas */
DATA check_reduce;
    Length carray_result $ 40;
    Array narray [4] (30 16 8 5);
    Array carray [3] $ ("Nathan" "wrote" "this");
    sum_result = reducen("sum", narray);
    mod_result = reducen("mod", narray);
    carray_result = reducec("cats", carray);
    Output;
    Keep sum_result mod_result carray_result;
Run;

Proc Print data = check_reduce noobs;
    Title "reducen / reducec check (sum=59, mod=1)";
Run;
