# musort 2.0.0

The MATLAB and GNU Octave version of the Stata command `usort` 2.0.0. It works on a table (MATLAB) or on a scalar struct of column vectors (MATLAB and Octave). Base MATLAB only, no toolboxes.

```matlab
S.make = {'VW Golf'; 'Audi'; 'AMC'; ''; 'VW Polo'};
S.mpg  = [30; 25; 18; 22; 30];
R = usort(S, '-mpg make');
R = usort(S, 'make', 'First', 'VW, pos');
R = usort(S, 'make', 'Subset', S.mpg > 20);
[R, p] = usort(S, 'make', 'Locale', 'cs_CZ');   % Java collator (MATLAB)
```

The rules are the same in every version:

- **Stable:** tied rows keep their original order.
- **Values:** numbers are compared as numbers, and text by the collation rules of a locale.
- **Missing values** (and empty strings) come last. `mfirst` puts them first, and `ignorem` sorts them as ordinary values.
- **`first` / `last`:** words whose rows come first (in the order of the words) or last (the first word very last). A word matches exactly, as a substring (`pos`/`rpos`) or as a regular expression (`regex`), optionally regardless of case. Numbers are matched as text and as numbers; categories/factors are matched by their labels.
- **Descending keys** (`-name`) reverse the whole order of that key, missing values and words included.
- **`subset`:** only the selected rows are sorted, among their own positions; the other rows do not move.
- **`by`:** the rows are sorted within groups.
- **Invalid calls** (`mfirst` with `mlast`, a detached sign, an unknown column, a bad regular expression) raise an error, and the data are not changed.

Text is collated by `java.text.Collator` when Java is available (MATLAB). Without Java (GNU Octave), code points are used with ASCII case ignored first; pass `'Collate'` for other rules. Options: `By`, `Subset`, `First`, `Last`, `FirstMode`, `LastMode`, `IgnoreCase`, `MFirst`, `MLast`, `IgnoreM`, `Locale`, `Strength` (1–4), `Format`, `Collate`.

Tests: `cd tests; test_musort`.
