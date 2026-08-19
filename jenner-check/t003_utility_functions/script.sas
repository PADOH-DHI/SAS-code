/*----------------------------------------------------------------------------
Jenner compatibility bundle for PADOH-DHI/SAS-code.

Adapted from sas/functions/utility.sas: defines the capitalize_first,
randsequence, basename, and dirname PROC FCMP routines taken verbatim from
the source repo, then calls each with small inline data, mirroring the
checks in tests/test_functions_utility.sas (including seeding the random
stream the same way, via streaminit, for reproducible output).
----------------------------------------------------------------------------*/

PROC FCMP outlib = Work.Functions.Utility;
    /*------------------------------------------------------------------------
    Capitalize the first word of a character value.
    */
    Subroutine capitalize_first(charvar $);
        Outargs charvar;
        first_word = scan(charvar, 1);
        first_letter = substr(first_word, 1, 1);
        first_letter_position = find(charvar, first_letter);
        substr(charvar, first_letter_position, 1) = upcase(first_letter);
    Endsub;

    /*------------------------------------------------------------------------
    Choose a random number from a sequence.
    */
    Function randsequence(low, high, step);
        step_range = floor((high - low) / step) + 1;
        step_count = floor(rand('UNIFORM') * step_range);
        return(low + step * step_count);
    Endsub;

    /*------------------------------------------------------------------------
    Extract the base file name from a file path.
    */
    Function basename(filepath $) $ 260;
        Length norm_path $ 260;
        norm_path = tranwrd(filepath, '\', '/');
        file_pieces = countw(norm_path, '/');
        base_name = scan(norm_path, file_pieces, '/');
        Return(strip(base_name));
    Endsub;

    /*------------------------------------------------------------------------
    Extract the directory path from a file path.
    */
    Function dirname(filepath $) $ 260;
        Length filepath_ $ 260;
        filepath_ = strip(filepath);
        base_name = basename(filepath_);
        path_length = lengthn(filepath_);
        base_length = lengthn(base_name);
        dir_name = substr(filepath_, 1,  path_length - base_length - 1);
        Return(strip(dir_name));
    Endsub;
Run;

Options cmplib = Work.Functions;

/* Exercise capitalize_first, mirroring tests/test_functions_utility.sas */
DATA check_strings;
    Length sentence $ 40;
    Array cases [3] $ 40 ("non-empty string" "...ellipses" "Not changed at all");
    Do idx = 1 to dim(cases);
        sentence = cases[idx];
        Call capitalize_first(sentence);
        Put sentence=;
    End;
Run;

/* Exercise basename / dirname, mirroring the two path styles in
   tests/test_functions_utility.sas */
DATA check_paths;
    Length inpath $ 60 base dir $ 260;
    inpath = "C:/users/username/documents/readfruit.sas"; base = basename(inpath); dir = dirname(inpath); output;
    inpath = "This\is\totally fake\but hey.txt";          base = basename(inpath); dir = dirname(inpath); output;
    Keep inpath base dir;
Run;

Proc Print data = check_paths noobs;
    Title "basename / dirname checks";
Run;

/* Exercise randsequence with a seeded stream, same idiom as
   tests/test_functions_utility.sas (Call streaminit before drawing) */
DATA check_randsequence;
    Call streaminit(8118);
    Do i = 1 to 5;
        draw = randsequence(1, 100, 1);
        in_range = (1 <= draw <= 100);
        output;
    End;
    Keep i draw in_range;
Run;

Proc Print data = check_randsequence noobs;
    Title "randsequence checks (all draws should be in [1,100])";
Run;
