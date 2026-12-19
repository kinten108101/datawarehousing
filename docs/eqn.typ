= Appendix 4. Analytical Model and Mathematical Formulas

The prototype accepts four normalized component values per theme and cursor position:

$ S_"final"(t) = op("clamp")_(0,1)(w_s S(t) + w_m M(t) + w_n N(t) + w_w W(t)) $

where $S$ is seasonal interest, $M$ is momentary interest, $N$ is sentiment, and $W$ is weather suitability. The weights are normalized by their total before scoring. In the current QML helper, a total at or below 0.0001 falls back to four equal weights; invalid or negative values should still be rejected at the input boundary in a production version.

The intended momentary feature is:

$ M(t) = norm(R_(7d)(t) / A_"seasonal"(t)) $

The current UI does not derive this ratio from live observations; it reads a predefined normalized series. Thus, the formula describes the intended analytical feature, not a measured model result.

For rain, the implementation applies:

$ W'_"outdoor" = op("clamp")_(0,1)(W - 0.55 r) $

$ W'_"indoor" = op("clamp")_(0,1)(W + 0.14) $

where $r$ is the theme's configured rain sensitivity. Event boosts modify momentary interest, holiday simulation adds 0.14 to seasonal interest, viral simulation multiplies momentary interest by 1.22, and cold simulation applies theme-specific changes. Modified values are capped to $[0,1]$. Themes are ranked in descending composite score; the backup is the first ranked indoor theme, or the last-ranked theme if all candidates are outdoor.

