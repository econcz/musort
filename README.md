# musort — Stable, Locale-Aware Sorting for MATLAB and GNU Octave

[![View musort on File Exchange](https://www.mathworks.com/matlabcentral/images/matlab-file-exchange.svg)](https://www.mathworks.com/matlabcentral/fileexchange/185451-musort)

![musort: every value in its place, in the order of your language](resources/musort.png)

**musort** is the MATLAB and GNU Octave version of the Stata command `usort` 2.0.0. It sorts a table (MATLAB) or a scalar struct of column vectors (MATLAB and Octave) **stably** (tied rows keep their original order), compares **numbers as numbers** and **text by a collation** (an approximation of the Unicode root collation, or the rules of a locale through Java or a `'Collate'` function), places **missing values** first, last or among the ordinary values, moves rows that match **words** (exactly, as a substring or as a regular expression) to the **top** or the **bottom** of a key, and sorts a **subset of rows in place** while the other rows stay where they are. It reproduces the results of Stata's `usort` row for row and needs base MATLAB only, no toolboxes.

The command is described in the help file of Stata's `usort` (Bolotov, 2024), see [Bibliography](#bibliography). musort shares its rules with the Stata command and with the [other versions](#other-versions) for Python, R and Julia; the [MATLAB-specific differences](#matlab-specific-differences) are listed below. Changes between versions are listed in [CHANGELOG.md](CHANGELOG.md).

## Contents

- [Installation](#installation)
- [Quick Start](#quick-start)
- [How usort Works](#how-usort-works): [Order of the Values](#order-of-the-values), [Words That Come First or Last](#words-that-come-first-or-last), [Selected Rows and Groups](#selected-rows-and-groups), [Keys](#keys), [Collation](#collation)
- [Examples](#examples):
  [1. Missing Values First](#1-missing-values-first),
  [2. Several Descending Keys](#2-several-descending-keys),
  [3. Sorting a Subset of Rows](#3-sorting-a-subset-of-rows),
  [4. Groups and a Substring That Comes First](#4-groups-and-a-substring-that-comes-first),
  [5. Numbers That Come First and Last](#5-numbers-that-come-first-and-last),
  [6. Categories](#6-categories),
  [7. A Regular Expression Regardless of Case](#7-a-regular-expression-regardless-of-case),
  [8. Sorting a Range of Rows](#8-sorting-a-range-of-rows),
  [9. Locales](#9-locales),
  [10. Missing Values and Descending Order](#10-missing-values-and-descending-order)
- [User Reference](#user-reference)
- [Warnings and Troubleshooting](#warnings-and-troubleshooting)
- [Limitations](#limitations)
- [Speed](#speed)
- [MATLAB-Specific Differences](#matlab-specific-differences)
- [Other Versions](#other-versions)
- [Citing](#citing)
- [Acknowledgments](#acknowledgments) · [Bibliography](#bibliography) · [License](#license)

## Installation

**MATLAB R2016b or later.** Install musort from [File Exchange](https://www.mathworks.com/matlabcentral/fileexchange/185451-musort) or open [musort.mltbx](https://github.com/econcz/musort/releases/download/v2.0.4/musort.mltbx). No additional toolbox is required.

**GNU Octave 11 or later.** Install the package once and load it in each new session:

```octave
pkg install "https://github.com/econcz/musort/releases/download/v2.0.4/musort-2.0.4.tar.gz"
pkg load musort
S.x = [3; 1; 2];
R = usort(S, 'x');
disp(R.x)  % 1, 2, 3
```

The [2.0.4 release](https://github.com/econcz/musort/releases/tag/v2.0.4) includes a detached OpenPGP signature (`.asc`) for each download. In either environment, Java is needed only for `Locale` and `Strength`. The default collation and custom `Collate` functions work without Java.

To use the source in MATLAB or GNU Octave, download or clone the repository and add its folder to the path:

```matlab
addpath('/path/to/musort')
```

The conda channel `ilyabolotov` has the package `matlab-musort` (`conda install -c ilyabolotov matlab-musort`). Start MATLAB or Octave from that environment and run `addpath(fullfile(getenv('CONDA_PREFIX'), 'share', 'matlab', 'musort'))`.

Tables, string arrays, `categorical`, `datetime` and `duration` are used when the MATLAB version has them; in Octave, pass a scalar struct of column vectors and cell arrays of text. From the source folder, run `cd tests; test_musort` to check the installation.

## Quick Start

```matlab
S.make = {'VW Golf'; 'Audi'; 'AMC'; ''; 'VW Polo'};
S.mpg  = [30; 25; 18; 22; 30];

R = usort(S, '-mpg make');                   % mpg descending, then make
R = usort(S, 'make', 'First', 'VW, pos');    % makes that contain VW first
R = usort(S, 'make', 'Subset', S.mpg > 20);  % only these rows move
[R, p] = usort(S, '-mpg make');              % p: the row positions
```

`usort` returns the sorted table or struct and the row positions `p` such that the sorted data are the rows `p` of the input.

## How usort Works

### Order of the Values

- The sort is **stable**: rows with equal keys keep their original order.
- **Numbers** are compared as numbers, so that `-10 < -5 < -0.5 < 2`.
- **Text** is compared by a collation: letters first, then accents, then case, so that `čaj` comes before `Cesta` in English and after it in Czech.
- **Missing values** (`NaN`, `''`, `""`, `<missing>`, `<undefined>` and `NaT`) come **last** by default, or **first** with `'MFirst', true`. With `'IgnoreM', true` they are sorted as ordinary values: empty text before all other text, `NaN` after all numbers.
- A **descending key** (`-name`) reverses the whole order of that key, missing values and words included: `'-x'` puts the missing values first, like Stata's `gsort -x, mfirst`.

### Words That Come First or Last

- `'First'` lists words whose rows come **first**, in the order of the words; `'Last'` lists words whose rows come **last**, the first word very last. Within the rows of one word, and among the other rows, the values are sorted as usual.
- A word matches the **text** of a value: **exactly** (default), as a **substring** (`pos`, searched from the left, or `rpos`, from the right) or as a **regular expression** (`regex`, the syntax of `regexp`). The mode is given with `'FirstMode'`/`'LastMode'` or, as in Stata, at the end of the text: `'First', 'VW, pos'`.
- `'IgnoreCase', true` matches the words regardless of case.
- In one text, words are separated by blanks, and a word with blanks is written in double quotes (`'"VW Golf" Audi'`); a cell array gives one word per element. Apostrophes and backslashes are kept (`O'Brien`, `\d+`). An empty word matches nothing.
- **Numbers** are matched as text, formatted with `'Format'` (default `'%.15g'`), and, with an exact word, as numbers too (`'First', '3'` matches `3`). **Categories** are matched by their labels.
- A **missing value** reads `'.'` for the words, as in Stata (`'First', '., pos'` moves the missing values first), unless `'IgnoreM', true`.

### Selected Rows and Groups

- `'Subset'` (a logical vector with one value per row, or row positions) sorts **only the selected rows, among their own positions**; the other rows do not move. Positions outside `1:n` are ignored, and an empty subset sorts nothing.
- `'By'` sorts the rows **within groups**. The groups themselves are put in ascending order first, text by code point (byte order) as Stata's `sort` does. With both `'By'` and `'Subset'`, all rows are put in group order and the selected rows are sorted within their groups.

### Keys

- `keys` is one text or a cell or string array of variable names, each with an optional attached `+` (ascending, default) or `-` (descending): `'-mpg price'`.
- `*` and `?` wildcards are expanded (`'p*'`); repeated variables and the `'By'` variables are skipped.
- A sign followed by a blank (`'- mpg'`) is an error, as in Stata.

The order is computed from three numeric keys per variable: a class (missing first, words that come first, ordinary values, words that come last, missing last), the rank of the word, and the value itself (numbers and category codes) or its rank in the collation order (text). For a descending variable the three keys are negated. The keys and the original position are then sorted together with `sortrows`, which makes the sort stable.

### Collation

- **By default** (MATLAB and Octave), text is ordered by an approximation of the Unicode root collation: letters without accents and case first, then accents, then case (lowercase first). The result is the same in MATLAB and in Octave.
- **With `'Locale'` or `'Strength'`** (MATLAB or Octave with Java), text is ordered by `java.text.Collator` with the rules of that locale.
- **With `'Collate'`**, a function handle returns the sort keys (a numeric vector or a cell array of text) for a cell array of text.

## Examples

Each example below uses the 14 cars from Stata's `auto` data set and is self-contained; the output shown was produced by running it with musort 2.0.0 in MATLAB R2026b, and examples 1–5 and 7–10 give the same result in GNU Octave 11.3. The same examples are in the help file of Stata's `usort`.

```matlab
cars.make = {'AMC Concord'; 'Buick Opel'; 'Cad. Deville'; 'Linc. Mark V'; ...
             'Linc. Versailles'; 'Merc. Bobcat'; 'Merc. Zephyr'; ...
             'Olds Starfire'; 'Pont. Sunbird'; 'Audi 5000'; 'Datsun 210'; ...
             'Subaru'; 'VW Diesel'; 'VW Rabbit'};
cars.mpg = [22; 26; 14; 12; 14; 22; 20; 24; 24; 17; 35; 35; 41; 25];
cars.price = [4099; 4453; 11385; 13594; 13466; 3829; 3291; 4195; 4172; ...
              9690; 4589; 3798; 5397; 4697];
cars.rep78 = [3; NaN; 3; 3; 3; 4; 3; 1; 2; 5; 5; 5; 5; 4];
cars.foreign = [repmat({'Domestic'}, 9, 1); repmat({'Foreign'}, 5, 1)];
```

### 1. Missing Values First

```matlab
R = usort(cars, 'rep78', 'MFirst', true);
R.make(1:4)', R.rep78(1:4)'
```

```
{'Buick Opel'}    {'Olds Starfire'}    {'Pont. Sunbird'}    {'AMC Concord'}
   NaN     1     2     3
```

### 2. Several Descending Keys

```matlab
[R, p] = usort(cars, '-mpg -price');
R.make(1:4)', p(1:4)'
```

```
{'VW Diesel'}    {'Datsun 210'}    {'Subaru'}    {'Buick Opel'}
    13    11    12     2
```

### 3. Sorting a Subset of Rows

Only the domestic cars are sorted; the foreign cars stay in rows 10–14.

```matlab
R = usort(cars, '-mpg -price', 'Subset', strcmp(cars.foreign, 'Domestic'));
R.make'
```

```
Buick Opel, Olds Starfire, Pont. Sunbird, AMC Concord, Merc. Bobcat,
Merc. Zephyr, Linc. Versailles, Cad. Deville, Linc. Mark V, Audi 5000,
Datsun 210, Subaru, VW Diesel, VW Rabbit
```

### 4. Groups and a Substring That Comes First

Within each group, the makes that contain `VW` come first.

```matlab
R = usort(cars, 'make', 'By', 'foreign', 'First', 'VW, pos');
R.make'
```

```
AMC Concord, Buick Opel, Cad. Deville, Linc. Mark V, Linc. Versailles,
Merc. Bobcat, Merc. Zephyr, Olds Starfire, Pont. Sunbird, VW Diesel,
VW Rabbit, Audi 5000, Datsun 210, Subaru
```

### 5. Numbers That Come First and Last

Repair record 3 comes first and 1 last; the missing value stays last.

```matlab
R = usort(cars, 'rep78', 'First', '3', 'Last', '1');
R.rep78'
```

```
     3     3     3     3     3     2     4     4     5     5     5     5     1   NaN
```

### 6. Categories

A `categorical` variable is matched by its labels (Stata: by its value labels); this example needs MATLAB tables. In Octave, a text variable gives the same result.

```matlab
T = struct2table(cars);
T.foreign = categorical(T.foreign);
R = usort(T, 'foreign', 'First', 'Foreign');
R(1:3, {'make', 'foreign'})
```

```
         make         foreign
    ______________    _______

    {'Audi 5000' }    Foreign
    {'Datsun 210'}    Foreign
    {'Subaru'    }    Foreign
```

### 7. A Regular Expression Regardless of Case

```matlab
R = usort(cars, 'make', 'First', '^(linc|merc), regex', 'IgnoreCase', true);
R.make(1:5)'
```

```
{'Linc. Mark V'}    {'Linc. Versailles'}    {'Merc. Bobcat'}    {'Merc. Zephyr'}    {'AMC Concord'}
```

### 8. Sorting a Range of Rows

The first ten rows are sorted by price (Stata: `usort price in 1/10`); rows 11–14 do not move.

```matlab
R = usort(cars, 'price', 'Subset', 1:10);
R.price'
```

```
3291  3829  4099  4172  4195  4453  9690  11385  13466  13594  4589  3798  5397  4697
```

### 9. Locales

The same words in three locales (MATLAB or Octave with Java):

```matlab
W.w = {'Zebra'; 'čaj'; 'Hrad'; 'Ångström'; 'Chata'; 'Cesta'};
for l = {'en_US', 'cs_CZ', 'sv_SE'}
    R = usort(W, 'w', 'Locale', l{1});
    disp([l{1} ': ' strjoin(R.w', ' ')])
end
```

```
en_US: Ångström čaj Cesta Chata Hrad Zebra
cs_CZ: Ångström Cesta čaj Hrad Chata Zebra
sv_SE: čaj Cesta Chata Hrad Zebra Ångström
```

In Czech, `č` follows `c` and `ch` follows `h`; in Swedish, `Å` follows `z`. Without `'Locale'`, `usort(W, 'w')` gives the English order for these words.

### 10. Missing Values and Descending Order

```matlab
X.x = [3; NaN; -1; 2];
R = usort(X, 'x');                 % -1    2    3  NaN
R = usort(X, 'x', 'MFirst', true); % NaN  -1    2    3
R = usort(X, '-x');                % NaN   3    2   -1
```

## User Reference

```matlab
[T, p] = usort(T, keys, Name, Value, ...)
```

**Arguments**

- `T` : *table or scalar struct of column vectors*<br>
  The data. Variables may be numeric, logical, cell arrays of text, string arrays, `categorical`, `datetime` or `duration`.
- `keys` : *char, string or cell array*<br>
  Variable names with an optional attached `+` or `-`; wildcards `*` and `?`.

**Name-value options**

- `'By'` : *char, string or cell array*<br>
  Group variables; the rows are sorted within the groups.
- `'Subset'` : *logical vector or row positions*<br>
  Only these rows are sorted, among their own positions. A logical vector must have one value per row; positions outside `1:n` are ignored.
- `'First'`, `'Last'` : *char, string or cell array*<br>
  Words whose rows come first or last; a text may end in `', pos'`, `', rpos'` or `', regex'`.
- `'FirstMode'`, `'LastMode'` : *`'exact'`, `'pos'`, `'rpos'` or `'regex'`*<br>
  How the words are matched (Stata's names `strpos`, `ustrpos`, `strrpos`, `ustrrpos`, `regexm` and `ustrregexm` are accepted too).
- `'IgnoreCase'` : *logical*<br>
  Match the words regardless of case.
- `'MFirst'`, `'MLast'`, `'IgnoreM'` : *logical*<br>
  Missing values first, last (default) or sorted as ordinary values (they are then not matched by the words).
- `'Locale'` : *char*<br>
  A Java locale such as `'cs_CZ'` (MATLAB or Octave with Java).
- `'Strength'` : *1 to 4*<br>
  The strength of the Java collator (primary to identical).
- `'Format'` : *char*<br>
  The `sprintf` format of numbers matched as text; default `'%.15g'`.
- `'Collate'` : *function handle*<br>
  A function that maps a cell array of text to sort keys (a numeric vector or a cell array of text).

**Outputs**

- `T` : the sorted table or struct;
- `p` : the row positions, so that the sorted data are the rows `p` of the input.

## Warnings and Troubleshooting

Invalid calls raise an error with the identifier `usort:invalid` before anything is sorted, so the data are never changed:

```matlab
>> usort(cars, '- mpg')
Error using usort
a sign must be attached to a name: '-'
```

The messages are:

- `MFirst and MLast may not be combined`;
- `a sign must be attached to a name: '-'` and `variable y not found`;
- `First: mode must be exact, pos, rpos or regex` and an invalid regular expression;
- `Strength must be 1 to 4`, `invalid format '...'`, `Subset must have one value per row`;
- `options must be name-value pairs`, `unknown option ...` and `T must be a table or a scalar struct`.

| Symptom | Cause | What to do |
|---|---|---|
| Text order differs from Stata | the approximation of the root collation is used | pass `'Locale'` (with Java) or `'Collate'` |
| `'Locale'` sorts `co-op` after `coop` | `java.text.Collator` ignores spaces and hyphens | leave out `'Locale'` for English, or pass `'Collate'` |
| `'First', '0.5, pos'` matches other rows than in Stata | Stata formats numbers with `%21.0g` (`.5`), musort with `%.15g` (`0.5`) | pass `'Format'` or match exactly |
| A word with blanks does not match | words in one text are split at blanks | put it in double quotes or pass a cell array |

## Limitations

- **Without `'Locale'` or `'Collate'`**, text is ordered by an approximation of the Unicode root collation. It agrees with ICU (Stata) for ordinary letters and accented Latin letters, but the relative order of ASCII punctuation (`\`, `'`, `-`, `.`, `_`) and of some letters (`Ø`, `Æ`, `ł`) may differ.
- **With `'Locale'`**, `java.text.Collator` differs from ICU in places: it ignores spaces and hyphens, so `New York` may follow `Newark`.
- There is one kind of missing value; Stata's `.a`–`.z` have no equivalent.
- The sort is done in memory; `usort` returns the sorted data and there is no "sorted by" flag.

## Speed

Seconds for one million rows (best of three; Apple M5 Max, MATLAB R2026b). `x` is a number with 1% missing values, `s` a random eight-letter string, `g` a group number 0–99.

| Case | `sort` | musort 2.0.0 | Stata `sort`/`gsort` | Stata `usort` 2.0.0 |
|---|---:|---:|---:|---:|
| `x` ascending | 0.021 | 0.074 | 0.180 | 0.186 |
| `x` descending | | 0.068 | 0.379 | 0.275 |
| `s` ascending | 0.074 | 2.974 | 0.168 | 0.517 |
| `s` descending | | 2.925 | 0.306 | 0.656 |
| `g` ascending, `x` descending | | 0.084 | 0.442 | 0.317 |
| `x` by `g` | | 0.088 | | 0.338 |
| `x` for half of the rows | | 0.042 | | 0.528 |
| `s` with `'First', 'a, pos'` | | 3.337 | | 0.720 |

Numbers are sorted faster than by Stata. Text is slower than `sort`, which compares code points, because each distinct string gets a collation key in MATLAB code. GNU Octave 11.3 sorts numbers about twice as slowly as MATLAB (e.g. 0.13 s for `x` descending) and text much more slowly (about 24 s for one million distinct strings), because its loops are not compiled.

## MATLAB-Specific Differences

- Positions in `'Subset'` are 1-based; positions outside `1:n` are ignored (Python counts negative positions from the end).
- `'Format'` defaults to `'%.15g'` (Stata: `%21.0g`), so `0.5` reads `0.5` rather than `.5`.
- Locale rules use `java.text.Collator` instead of ICU. Without Java, use the default approximation or `'Collate'`.
- `categorical` variables are compared by their category order and matched by their labels; `datetime` and `duration` are compared as numbers.
- Regular expressions use the host's `regexp` syntax. Octave validates them with `regexp` even when Java is available.

## Other Versions

The same command, with the same rules and the same examples, exists for:

- **Stata**: [usort](https://github.com/econcz/stata-usort) 2.0.0 (SSC: `ssc install usort`);
- **Python**: [pyusort](https://github.com/econcz/pyusort) (pandas);
- **R**: [rusort](https://github.com/econcz/rusort) (data frames, ICU through stringi);
- **Julia**: [USort.jl](https://github.com/econcz/USort.jl) (NamedTuples, Dicts and DataFrames).

## Citing

If you use usort in your work, please cite

> Bolotov, I. (2024). USORT: Stata module to perform locale-based ascending and descending sort that supports conditional statements, observation ranges, and user-defined handling of substrings and missing values. Statistical Software Components S459385, Boston College Department of Economics. https://ideas.repec.org/c/boc/bocode/s459385.html

and the version of the package you used:

musort, version 2.0.4: Stable, locale-aware sorting for MATLAB and GNU Octave [MATLAB and GNU Octave package]. [https://github.com/econcz/musort](https://github.com/econcz/musort)

```bibtex
@software{musort,
  author  = {Bolotov, Ilya},
  title   = {musort: Stable, Locale-Aware Sorting for MATLAB and GNU Octave},
  version = {2.0.4},
  url     = {https://github.com/econcz/musort}
}
```

## Acknowledgments

The preparation of version 2.0.0 — code, tests and documentation — was assisted by Claude (Anthropic), an AI assistant.

## Bibliography

- Bolotov, I. (2024). USORT: Stata module to perform locale-based ascending and descending sort. Statistical Software Components S459385, Boston College Department of Economics.
- Unicode Consortium. *Unicode Technical Standard #10: Unicode Collation Algorithm*. https://www.unicode.org/reports/tr10/

## License

MIT License — see the [LICENSE](LICENSE) file.
