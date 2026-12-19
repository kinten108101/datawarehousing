= Appendix 2. Detailed Database Schema

#figure(
  image("images/Physical DW Schema.png", width: 100%),
  caption: [Physical star schema proposal, including keys, data types, and analytical measures; it is a design artifact, not a deployed database.]
)

#table(
  columns: (38mm, 1fr),
  inset: 6pt,
  table.header[*Table*][*Key Attributes*],
  [`dim_date`], [`date_key` PK, `full_date`, day, month, quarter, year, season],
  [`dim_theme`], [`theme_key` PK, theme name, keywords, segment, outdoor, rain sensitivity, active],
  [`dim_segment`], [`segment_key` PK, segment name],
  [`dim_weather`], [`weather_key` PK, temperature, precipitation, weather class],
  [`fact_signal`], [`date_key`, `theme_key`, `segment_key`, `weather_key`, search interest, mentions, scores],
)
