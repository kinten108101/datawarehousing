= SQL Scripts

The repository contains PostgreSQL/TiDB-compatible DDL in `sql/01_init_dw.sql`, including `dw.fact_theme_signal`, dimensions, model weights, events, feedback, and `raw.ingest_audit`. The following is an illustrative schema fragment for the report's conceptual grain. The implemented table name and grain are `dw.fact_theme_signal`, and the detailed schema drawing should be reconciled with the committed DDL before future migrations.

```sql
CREATE TABLE fact_signal (
    date_key       INTEGER NOT NULL REFERENCES dim_date(date_key),
    theme_key      INTEGER NOT NULL REFERENCES dim_theme(theme_key),
    segment_key    INTEGER NOT NULL REFERENCES dim_segment(segment_key),
    weather_key    INTEGER NOT NULL REFERENCES dim_weather(weather_key),
    search_interest NUMERIC(5, 4),
    mention_count  INTEGER NOT NULL DEFAULT 0,
    seasonal_score NUMERIC(5, 4) NOT NULL CHECK (seasonal_score BETWEEN 0 AND 1),
    momentary_score NUMERIC(5, 4) NOT NULL CHECK (momentary_score BETWEEN 0 AND 1),
    sentiment_score NUMERIC(5, 4) NOT NULL CHECK (sentiment_score BETWEEN 0 AND 1),
    weather_score  NUMERIC(5, 4) NOT NULL CHECK (weather_score BETWEEN 0 AND 1),
    PRIMARY KEY (date_key, theme_key, segment_key, weather_key)
);

CREATE INDEX fact_signal_theme_date_idx
    ON fact_signal (theme_key, date_key);
```

