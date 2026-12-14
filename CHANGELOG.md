# Changelog

## 2.0.1 (14 December 2026)

- Fix regular expression validation in GNU Octave when Java is enabled.
- Use Octave's Java interface for `Locale` and `Strength`. Preserve the
  original order of ties and handle supplementary Unicode characters.
- Add an installable GNU Octave package to the GitHub release.

## 2.0.0 (10 December 2026)

- First version: a port of the Stata command usort 2.0.0.
- Words keep apostrophes and backslashes (e.g. `O'Brien`, `a\b`).
- A missing value reads `"."` for the words unless `IgnoreM` is given, as in
  Stata; a numeric missing value sorts after all numbers within a word.
- An empty subset sorts nothing; subset positions outside the data are
  ignored.
- Text `By` groups are ordered by code point (byte order), as Stata's `sort`.
- Numbers are formatted as text only when words are given (faster).
- Without `Locale` or `Strength`, MATLAB uses the same approximation of
  the root collation as Octave (Java ignored spaces and hyphens).
- Help text and README rewritten; `resources/mpackage.json` added.
- The GitHub release carries `musort.mltbx` with the File Exchange metadata: tags, a cover image (`resources/screenshot.png`) and the supported releases.
