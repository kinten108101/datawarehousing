#set document(title: "Đà Lạt Data Warehouse and Decision Support System", author: "CSE-HCMUT Student Team")
#set page(
  paper: "a4",
  margin: (left: 25mm, right: 20mm, top: 22mm, bottom: 22mm),
  footer: context [
    #set text(size: 9pt, fill: rgb("#555"))
    #h(1fr)
    #counter(page).display("1")
  ],
)
#set text(font: "Times New Roman", size: 11pt, lang: "en")
#set par(justify: true, leading: 0.72em, first-line-indent: 1.25em)
#set heading(numbering: "1.")
#show heading.where(level: 1): it => [
  #pagebreak(weak: true)
  #v(6pt)
  #text(size: 16pt, weight: "bold")[#it]
  #v(8pt)
]
#show heading.where(level: 2): it => text(size: 13pt, weight: "bold")[#it]
#show heading.where(level: 3): it => text(size: 11.5pt, weight: "bold")[#it]
#show link: underline

#let fig(img, caption) = [
  #figure(image(img, width: 92%), caption: caption)
]

#let note(body) = block(
  width: 100%,
  inset: 10pt,
  radius: 3pt,
  fill: rgb("#f4f7fb"),
  stroke: (left: 3pt + rgb("#2c5aa0")),
)[#body]

#let status(tag, body) = [
  #block(fill: rgb("#eef3f8"), inset: 7pt, radius: 3pt, width: 100%)[
    *Implementation status:* `#tag`. #body
  ]
]

// Cover page
#place(center)[
  #rect(width: 160mm, height: 257mm, stroke: 3pt)
]
#place(center)[
  #rect(width: 158mm, height: 255mm, stroke: 1pt)
]
#align(center)[
  #v(8mm)
  #text(size: 15pt, weight: "bold")[VIETNAM NATIONAL UNIVERSITY HO CHI MINH CITY]
  #linebreak()
  #text(size: 15pt, weight: "bold")[HO CHI MINH CITY UNIVERSITY OF TECHNOLOGY]
  #linebreak()
  #text(size: 15pt, weight: "bold")[FACULTY OF COMPUTER SCIENCE AND ENGINEERING]

  #v(5mm)
  #image("images/Logo_bách_khoa-removebg-preview.png", width: 34mm)

  #v(5mm)
  #text(size: 14pt, weight: "bold")[CO4031 - DATA WAREHOUSE AND DECISION SUPPORT SYSTEMS]
  #v(3mm)
  #line(length: 145mm, stroke: 0.5pt)
  #v(4mm)
  #text(size: 18pt, weight: "bold", fill: rgb("#0000CC"))[
    ĐÀ LẠT TOURISM DATA WAREHOUSE AND \
    MARKETING DECISION SUPPORT SYSTEM
  ]
  #v(4mm)
  #line(length: 145mm, stroke: 0.5pt)

  #v(8mm)
  #grid(
    columns: (56mm, 85mm),
    column-gutter: 3mm,
    row-gutter: 5mm,
    align: (right, left),
    [*INSTRUCTOR:*], [Assoc. Prof. Dr. Võ Thị Ngọc Châu],
    [*STUDENT:*], [Lê Nguyễn Gia Bảo - 2210216],
    [], [Phan Quang Minh - 2252486],
    [], [Trương Xuân Sang - 2353045],
    [], [Nguyễn Tấn Hưng - 2352439],
    [], [Đỗ Thái Phong - 2352903],
  )
  #v(5mm)
  #text(size: 9pt)[HO CHI MINH CITY, DECEMBER 2026]
]
#pagebreak()

#heading(level: 1, numbering: none)[Abstract]
This report presents the design and prototype implementation of a data warehouse-based decision support system for Đà Lạt tourism marketing. The proposed system consolidates tourism search trends, weather information, customer segments, events, and tourism themes to support campaign timing and theme selection for an online travel agency.

The solution uses a classical two-level architecture with Google Trends, Open-Meteo, and supplementary tourism data as sources; Apache Spark and Scala as proposed data-staging technologies; PostgreSQL as the central analytical store; and a Qt/QML dashboard as the decision-support front end. A weighted model combines seasonal, momentary, sentiment, and weather components. The prototype also provides segment filtering, trend and signal exploration, what-if simulations, backup recommendations, weight presets, and campaign brief generation.

The repository currently contains a complete interactive QML prototype with predefined weekly and theme data. The Scala codebase contains a minimal Spark dependency configuration and a basic Scala entry point, while live Spark ETL and PostgreSQL integration remain to be completed. This status distinction is maintained throughout the report.

#heading(level: 1, numbering: none)[Table of Contents]
#outline(title: none, indent: auto)

= Introduction
== Background
Đà Lạt is an important tourism destination in Viet Nam. Tourist demand changes with seasonal cycles, public holidays, festivals, weather, and social-media or search trends. Tourism marketing organizations must select themes that match current customer interests while balancing long-term demand and short-term changes.

Online travel agencies operate in a highly competitive environment. Marketing teams need to choose a campaign theme, customer segment, timing, and supporting partners. A centralized data warehouse can combine distributed sources and provide a consistent analytical view for these decisions.

== Motivation
Traditional campaign decisions frequently rely on experience or limited historical reports. This approach may overlook emerging interest, misread a seasonal peak as a permanent change, or ignore weather and event effects. The project therefore proposes a DW-DSS that combines stable seasonal patterns with recent signals and provides transparent scenario analysis.

== Project Objectives
The objectives are to:
+ consolidate tourism-related data in a centralized warehouse;
+ analyze seasonal and momentary tourism trends;
+ identify promising themes and customer segments;
+ consider sentiment and weather;
+ provide an interactive marketing recommendation interface;
+ support what-if simulations and backup recommendations; and
+ generate concise campaign briefs for stakeholders.

== Project Scope
#table(
  columns: (35mm, 1fr),
  inset: 7pt,
  align: (left, left),
  table.header[*Scope*][*Content*],
  [Geographical], [Đà Lạt, Viet Nam],
  [Business], [Tourism advertising decisions for an OTA],
  [Data], [Search trends, weather, themes, segments, events, and supplementary tourism data],
  [Analytical], [Seasonal, momentary, sentiment, weather, composite scoring, and simulations],
  [Technology], [Scala, Apache Spark, PostgreSQL, Qt, and QML],
  [Users], [Marketing managers, content strategists, partner coordinators, and technical teams],
)

== Report Organization
The report contains six chapters. Chapter 1 introduces the project context and scope. Chapter 2 defines the business problem, stakeholders, KPIs, and requirements. Chapter 3 presents the proposed architecture, warehouse model, analytical approach, and technology choices. Chapter 4 describes the repository and distinguishes the implemented QML prototype from planned data and warehouse integration. Chapter 5 evaluates the evidence available and defines the tests needed for a production-ready system. Chapter 6 summarizes the work and future direction. References follow the six chapters; Appendix 1 is the teamwork report, with technical supporting material in subsequent appendices.

The report also maintains an explicit implementation status. A function or design is described as *implemented* only when source code exists in the repository, *partial* when a dependency or interface exists without end-to-end integration, and *proposed* when it is represented in the design but not in the committed implementation.

= Business Problem Definition
== Business Context
The marketing team of an OTA plans campaigns for Đà Lạt. It must decide where to invest content, which customer segment to address, how long to run the campaign, and how to respond to changing conditions. These decisions involve four related time horizons:

- *Long-term seasonality:* recurring demand associated with months or annual events;
- *Recent interest:* changes detected over a short window;
- *Public perception:* positive or negative sentiment surrounding a theme;
- *Operating conditions:* temperature, precipitation, holidays, and events.

Historical seasonality, recent search interest, sentiment, weather, and events should be considered together rather than independently. A theme that is historically popular may be unsuitable during rain, while a less established theme may become attractive because of a sudden search increase or event.

== Problem Statement
*Main problem.* How can an OTA identify promising advertising themes, select appropriate customer segments, and make timely decisions by combining seasonal tourism patterns, recent search trends, sentiment information, and weather conditions?

The system should identify the strongest themes, distinguish seasonal demand from short-term trends, detect changes in interest, evaluate external conditions, and present approximately one to three priorities with alternatives.

== Stakeholders
#table(
  columns: (52mm, 1fr),
  inset: 7pt,
  table.header[*Stakeholder*][*Responsibility*],
  [Marketing Manager], [Choose campaign themes, segment, timing, and resource allocation],
  [Content Strategist], [Develop copy and visual concepts from recommended themes],
  [Partner Coordinator], [Coordinate hotels, restaurants, attractions, and other partners],
  [Data/Technical Team], [Maintain sources, transformation, storage, model, and application],
)

== Business Questions
- *BQ1 – Tourism opportunity:* Which themes have the greatest current advertising potential?
- *BQ2 – Trend freshness:* Is interest rising because of a stable seasonal pattern or a temporary spike?
- *BQ3 – Customer segmentation:* Which segment is most relevant to a theme?
- *BQ4 – External conditions:* How do weather, holidays, or events affect attractiveness?
- *BQ5 – Alternatives:* If the leading theme is unsuitable, which theme can serve as backup?

== Business KPIs
- *Marketing effectiveness:* The ability to select relevant themes and segments.
- *Resource allocation effectiveness:* The ability to avoid unsuitable campaigns.
- *Decision speed:* The ability to reduce collection and analysis time.
- *Recommendation relevance:* The consistency of results with current conditions.

== Functional Requirements
The system should allow the user to:
+ select a campaign time window;
+ display trends over time;
+ compare tourism themes;
+ filter by customer segment;
+ view seasonal, momentary, sentiment, and weather indicators;
+ calculate and rank advertising opportunities;
+ run what-if simulations;
+ show backup recommendations;
+ generate a campaign brief; and
+ collect feedback.

== Non-Functional Requirements
#table(
  columns: (30mm, 1fr),
  inset: 7pt,
  table.header[*Requirement*][*Interpretation*],
  [Consistency], [Common formats and definitions across sources],
  [Maintainability], [Updates to themes, sources, events, and weights],
  [Usability], [Clear dashboards for non-technical users],
  [Performance], [Reasonable response times for dashboard operations],
  [Scalability], [Additional sources and analytical functions],
  [Reliability], [Missing and inconsistent data handling],
)

== Business Workflow
+ Select the intended campaign period.
+ Review trends and ranked themes.
+ Examine the signal breakdown and segment relevance.
+ Apply rain, cold, holiday, viral, or weight scenarios.
+ Review priority and backup themes.
+ Generate and copy a campaign brief.

= Proposed Solution
== Solution Overview
The proposed data warehouse-based decision support system (DW-DSS) centralizes the data required for campaign decisions and presents the results through an analytical interface. A decision-support system is useful here because the problem is semi-structured: managers combine measured indicators with business judgment rather than following a single deterministic rule [3]. The warehouse provides consistent, reusable data; the recommendation model converts normalized indicators into a ranking; and the front end exposes both the result and its contributing signals so that the manager can review rather than blindly accept a recommendation.

== System Architecture
=== Overall Architecture
The project follows a classical two-level architecture: operational source systems feed an ETL staging area, data are stored in a centralized warehouse, and front-end tools access the centralized analytical layer [2].

#figure(
  image("images/arch_4layer_2level_dalat_dss-Classical Two-Level ETL DW Architecture.png", width: 100%),
  caption: [Project architecture diagram: source systems, Spark/Scala staging, centralized storage, and decision-support front end.]
)

The source diagram includes DuckDB as an alternative or prototype storage option. PostgreSQL remains the target warehouse technology described in this report; neither database is connected to the current QML prototype.

=== Data Source Layer
- *Google Trends:* Search interest associated with theme keywords.
- *Open-Meteo:* Weather attributes such as temperature and precipitation.
- *Kaggle:* Supplementary tourism datasets selected according to scope and availability.

=== Data Processing Layer
Apache Spark and Scala are proposed for extraction, cleaning, normalization, keyword-theme mapping, aggregation, and loading.

=== Data Warehouse Layer
PostgreSQL is the proposed centralized relational storage. A star schema separates descriptive dimensions from the analytical fact table.

=== Decision Support Layer
Qt/QML provides the interactive dashboard, trend explorer, signal matrix, recommendations, simulations, settings, and campaign brief.

The logical data flow is:

+ source adapters collect trends, weather, themes, segments, and events;
+ the staging layer validates, cleans, maps, and normalizes records;
+ dimensions and fact records are loaded into PostgreSQL;
+ analytical functions calculate indicators and composite scores;
+ the front end receives ranked themes and presents scenarios and alternatives.

A centralized warehouse is preferred in this project because all tools access a consistent representation of date, theme, segment, weather, and source indicators. This is simpler than creating independent marts, although it requires stronger governance and shared definitions.

== Data Source Design
=== Google Trends
Search keywords are mapped to themes. Search interest is treated as a proxy for tourist attention and freshness, subject to the limitations of search-volume interpretation.

=== Weather Data
Temperature and precipitation help distinguish outdoor from indoor or rain-tolerant activities. Weather data can improve relevance but cannot determine tourist behavior alone.

=== Supplementary Tourism Data
A Kaggle dataset may supplement the search and weather signals. The exact dataset is not implemented in the repository, so the report does not claim a live integration or fixed data volume.

Any future ingestion should record provenance, collection period, geographic coverage, update frequency, license, and known quality limitations. These attributes should not be confused with analytical measures because their inclusion may require a separate granularity or a new dimension.

== Data Warehouse Design
=== Dimensional Modeling
The proposed star schema uses conformed dimensions and a central fact table, following dimensional-modeling principles [1]. It is suitable for filtering and aggregating by date, theme, segment, and weather.

#figure(
  image("images/Logical Star Schema.png", width: 100%),
  caption: [Logical star schema design from the project materials. The diagram uses `fact_theme_signal` and a daily composite key; `fact_signal` in this report is a simplified conceptual model whose name and grain should be aligned before implementation.]
)

=== Fact Table
`fact_signal` represents the combination of date, tourism theme, customer segment, and weather condition.

#table(
  columns: (32mm, 1fr),
  inset: 7pt,
  table.header[*Attribute*][*Description*],
  [Grain], [One record for date, theme, segment, and weather combination],
  [Measures], [Search interest, mention count, seasonal and momentary indicators, sentiment and weather scores],
  [Foreign keys], [`date_key`, `theme_key`, `segment_key`, `weather_key`],
)

=== Dimension Tables
- `dim_date`: full date and calendar attributes.
- `dim_theme`: theme name, keywords, classification, and outdoor or rain sensitivity.
- `dim_segment`: customer segment identifiers and names.
- `dim_weather`: temperature, precipitation, and weather classification.

=== Database Considerations
Dimension surrogate keys should provide stable joins. Primary and foreign-key constraints maintain referential integrity. Indexes should cover date range, theme, segment, and weather filters. Analytical fact-table loads should be idempotent and support validation.

#status("Proposed")[The star schema and table relationships are designed, but the repository does not yet contain a committed PostgreSQL implementation.]

== Analytical and Recommendation Model
=== Seasonal Trend Analysis
The seasonal component represents recurring historical demand. It supports planning by month or week and should be distinguished from sudden changes.

=== Momentary Trend Analysis
A momentary indicator is conceptually defined as:

$ M(t) = op("norm")(R_(7d)(t) / A_("seasonal")(t)) $

Here, $R_(7d)$ is recent search interest and $A_("seasonal")$ is the historical seasonal average.

=== Sentiment Analysis
The prototype stores an in-memory sentiment value for each theme and week. It is a normalized demo signal; the repository does not implement an NLP sentiment pipeline.

=== Weather Sensitivity
Outdoor themes have a rain-sensitivity value. Rain scenarios reduce outdoor weather scores according to sensitivity and improve indoor themes in the prototype. Cold scenarios favor cold-weather food or cafe themes and reduce cloud-glamping suitability.

=== Composite Recommendation Score
$ S(t) = w_1 S_"seasonal" + w_2 S_"momentary" + w_3 S_"sentiment" + w_4 S_"weather" $

where $w_1+w_2+w_3+w_4=1$. The default balanced weights are $0.25$, $0.30$, $0.25$, and $0.20$. The viral preset is $0.15/0.45/0.25/0.15$ and the safe preset is $0.30/0.15/0.20/0.35$.

=== Recommendation Strategy
Themes are filtered by activity and segment, evaluated at the selected cursor date, sorted by composite score, and reduced to a top-three display. The backup recommendation is the first ranked indoor theme; if none exists, the lowest-ranked theme is returned.

== What-If Simulation Design
#table(
  columns: (32mm, 1fr),
  inset: 7pt,
  table.header[*Scenario*][*Prototype behavior*],
  [Rain], [Reduces outdoor themes by rain sensitivity; improves indoor themes],
  [Cold weather], [Improves Hotpot and hilltop cafe, slightly penalizes cloud glamping],
  [Holiday peak], [Adds 0.14 to seasonal values],
  [Viral trend], [Multiplies momentary values by 1.22],
)

Balanced, viral, and safe presets change the recommendation weights. The interface supports reset and normalization of custom weights.

== Technology Selection
#table(
  columns: (30mm, 1fr),
  inset: 7pt,
  table.header[*Technology*][*Role and rationale*],
  [Scala], [Main language for processing and domain logic [5]],
  [Apache Spark], [Distributed extraction and transformation for larger datasets [4]],
  [PostgreSQL], [Centralized relational warehouse and analytical queries [6]],
  [Qt/QML], [Cross-platform, responsive desktop interface [9, 10]],
  [Google Trends], [Search-interest proxy [7]],
  [Open-Meteo], [Accessible weather observations [8]],
  [Kaggle], [Potential supplementary tourism data],
)

= Application Development
== Development Environment and Project Structure
=== Development Environment
The repository uses Scala 3.10.0, Apache Spark 4.2.0, and MUnit 1.3.6 for tests. Spark dependencies use Scala 2.13 compatibility for Spark usage under the Scala 3 build. The UI is implemented in Qt Quick/QML.

=== Project Structure
- `src/main/scala/`: Scala application entry point.
- `src/test/scala/`: MUnit tests.
- `pipe/`: pipeline-related workspace.
- `ui/`: QML application and reusable components.
- `ui/components/`: dashboard cards and controls.
- `ui/views/`: application views.
- `docs/`: architecture, database, presentation, and report files.
- `build.sbt`: Scala build configuration.

The repository boundary is important for implementation interpretation:

#table(
  columns: (44mm, 30mm, 1fr),
  inset: 6pt,
  table.header[*Repository area*][*Status*][*Evidence*],
  [`ui/`], [Implemented prototype], [QML views, components, store, signals, scenarios, language dictionary],
  [`build.sbt`], [Configured dependency layer], [Scala 3, Spark 4.2.0, and MUnit dependencies],
  [`src/main/scala/`], [Minimal], [One Scala entry point printing a greeting],
  [`src/test/scala/`], [Basic], [One MUnit example assertion],
  [`pipe/`], [No detailed pipeline], [No operational ETL job documented in the source],
  [`docs/*.drawio`], [Designed], [Architecture and logical star-schema diagrams],
)

== Data Pipeline and Warehouse Status
The intended end-to-end pipeline is source extraction, staging, validation and transformation, dimension loading, fact loading, then analytical queries. The repository currently implements none of the external ingestion or database stages; the pipeline description below records the design needed to connect the existing UI to a data-backed service.

#table(
  columns: (32mm, 36mm, 1fr),
  inset: 6pt,
  table.header[*Stage*][*Intended implementation*][*Repository evidence*],
  [Search trends], [Collect theme keywords and interest series for the campaign geography and period], [Predefined weekly arrays in `DssStore.qml`; no live Google Trends client],
  [Weather], [Retrieve date-aligned temperature and precipitation], [Predefined weather values; no Open-Meteo client],
  [Supplemental data], [Import a selected tourism dataset with source and license metadata], [No selected dataset or importer],
  [Transformation], [Validate dates and ranges, handle nulls and duplicates, normalize measures, map keywords to themes], [No Spark transformation job],
  [Warehouse load], [Upsert dimensions first, then load facts with valid foreign keys], [No PostgreSQL DDL, loader, or connection],
  [Analytics], [Query trend windows, compare themes and segments, rank by weighted score], [Equivalent prototype calculations execute against in-memory QML arrays],
)

For a future repeatable load, each ingestion batch should carry a source identifier, extraction timestamp, geographic scope, and batch status. Validation should quarantine invalid records rather than silently dropping them. Dimension records must be resolved before facts, and a unique key across the declared grain should prevent duplicate fact rows. These controls are proposed requirements, not implemented features.

== Decision Support Application Development
=== Prototype Data and Domain Configuration
The in-memory store defines four active tourism themes: Cloud Glamping, Seasonal Blooms, Hilltop Cafe, and Hotpot and Market. They represent a mix of outdoor and indoor experiences and correspond to Teens, Families, and Adults. The store also defines three events: Wild Sunflower Peak, Flower Festival and Christmas, and Cherry Blossom.

#table(
  columns: (38mm, 28mm, 24mm, 40mm),
  inset: 6pt,
  table.header[*Theme*][*Segment*][*Outdoor*][*Representative keywords*],
  [Cloud Glamping], [Teens], [Yes], [cloud hunting, glamping, camping],
  [Seasonal Blooms], [Families], [Yes], [wild sunflower, cherry blossom, flower fields],
  [Hilltop Cafe], [Adults], [No], [pine forest cafe, bakery, sunset],
  [Hotpot and Market], [Families], [No], [chicken hotpot, night market, winter food],
)

The store supplies twenty weekly points from October 10 to February 22. Each theme has separate predefined arrays for seasonal, momentary, sentiment, and weather signals. This structure supports deterministic UI behavior and scenario demonstrations, but it is not a substitute for source ingestion or a validated external dataset.

=== Main Dashboard
`Main.qml` hosts a frameless window, sidebar navigation, a stacked application view, and the campaign brief overlay.

=== Trend Explorer
`TrendExplorerCard.qml` displays the campaign time window and theme trends. It supports range presets and cursor selection.

=== Signal Matrix
`SignalMatrixPanel.qml` presents theme, segment, the seasonal-momentary-sentiment-weather mix, and composite score for comparison.

=== Recommendation Display
`TopRecommendationStrip.qml` ranks the top one to three themes and displays a sparkline, keywords, segment, freshness badge, and score.

=== Simulation Interface
`SimulationBar.qml` provides rain, cold, holiday, and viral toggles, weight presets, reset, and a compact backup recommendation.

=== Tourism Theme Management
`DanhMucCoSoView.qml` supports theme management, keywords, segments, outdoor status, rain sensitivity, and activation.

=== Event Management
`DanhMucSuKienView.qml` supports event names, date ranges, linked themes, boosts, and activation.

The prototype events apply momentary boosts to linked themes during a date-range match. The implemented example values are 0.18 for Wild Sunflower Peak, 0.22 for Flower Festival and Christmas, and 0.20 for Cherry Blossom. The event boost is scaled within `componentAt()` before the composite score is calculated.

=== Settings and Weight Configuration
`SettingsView.qml` exposes four normalized weights and language selection.

=== Campaign Brief Generation
`CampaignBriefModal.qml` summarizes top themes and backup options for manager, content, and partner roles. It supports copy and feedback actions.

== System Integration
The QML prototype currently uses `DssStore.qml` as a single in-memory store. Theme, event, weather, segment, and trend data are predefined. Analytical calculations occur in QML functions. Live transfer from external sources or PostgreSQL is not connected.

== Application Execution and Demonstration
The intended user workflow is:
+ launch the Qt application;
+ select a segment and campaign window;
+ inspect ranked themes and trends;
+ examine the signal matrix;
+ apply what-if conditions;
+ compare recommendations and backup; and
+ generate and copy a campaign brief.

= Evaluation
== Evaluation Objectives
Evaluation considers functional correctness, data quality, warehouse design, model behavior, recommendation relevance, usability, performance, and business usefulness.

== Functional Testing
#table(
  columns: (37mm, 1fr, 46mm),
  inset: 6pt,
  table.header[*Test Case*][*Expected Result*][*Evidence Status*],
  [Select time window], [Trend range and cursor stay within the selected window; visible series update], [Implemented in QML; not runtime-tested],
  [Change segment], [Only matching themes contribute to the displayed ranking], [Implemented in QML; not runtime-tested],
  [Change weights], [Weights are normalized and the composite ranking is recalculated], [Implemented in QML; not runtime-tested],
  [Enable rain], [Outdoor themes incur a penalty scaled by rain sensitivity; indoor themes receive a boost], [Implemented in QML; not runtime-tested],
  [Enable viral trend], [Momentary values increase and the ranking is recomputed], [Implemented in QML; not runtime-tested],
  [Generate brief], [The brief summarizes priority and backup themes for the chosen stakeholder role], [Implemented in QML; not runtime-tested],
  [Change language], [Visible labels switch between Vietnamese and English], [Implemented in QML; not runtime-tested],
)

#status("Code inspection only")[The listed interactions and backing QML functions exist in the prototype. The repository contains no automated UI test suite, executed test report, or captured demonstration evidence; therefore the table records expected behavior, not passing test results.]

== ETL and Data Quality Evaluation
Evaluation should be conducted after real extraction and warehouse loading are available. The following measures make quality checks reproducible:

#table(
  columns: (34mm, 1fr, 38mm),
  inset: 6pt,
  table.header[*Measure*][*Definition / check*][*Current result*],
  [Completeness], [Valid non-null required attributes divided by all expected required attributes], [Not measurable],
  [Duplicate rate], [Rows duplicating the declared fact grain divided by loaded fact rows], [Not measurable],
  [Referential integrity], [Fact foreign keys resolving to existing dimension rows], [Not measurable],
  [Transformation accuracy], [Cases matching expected normalized values divided by all controlled test cases], [Not measured],
  [Load success], [Committed valid rows divided by eligible extracted rows], [Not measurable],
  [Schema/grain], [Unique date-theme-segment-weather combination and valid one-to-many joins], [Design only],
)

No live dataset or ETL measurement is available, so completeness percentages, duplicate counts, and load rates are intentionally not invented. The logical and physical diagrams also differ in fact-table name and grain; the fact schema must be reconciled before the database validation can be considered complete.

== Analytical Model and Scenario Evaluation
The current arrays are normalized demonstration values, not observations. Validation should use a controlled fixture with known input values and verify both component adjustments and the final ordering.

#table(
  columns: (34mm, 1fr, 43mm),
  inset: 6pt,
  table.header[*Case*][*Expected calculation or behavior*][*Current evidence*],
  [Seasonal], [Historical recurring signal remains distinguishable from a short-term increase], [Illustrative series only],
  [Freshness], [Adjacent momentary delta at or above 0.025 is rising; at or below -0.025 is cooling], [Threshold implemented; untested],
  [Rain], [Outdoor weather score is reduced by rain sensitivity; indoor score receives a fixed boost], [Rule implemented; untested],
  [Cold], [Hotpot/cafe weather and momentary scores rise; cloud-glamping weather score falls], [Rule implemented; untested],
  [Holiday], [Seasonal score increases by 0.14, capped to [0,1]], [Rule implemented; untested],
  [Viral], [Momentary score is multiplied by 1.22 and capped to [0,1]], [Rule implemented; untested],
  [Composite], [Weighted values are combined, clamped to [0,1], then ranked descending], [Calculation implemented; untested],
)

The balanced, viral, and safe presets are respectively $(0.25, 0.30, 0.25, 0.20)$, $(0.15, 0.45, 0.25, 0.15)$, and $(0.30, 0.15, 0.20, 0.35)$ for seasonal, momentary, sentiment, and weather. Tests should verify that each preset sums to 1, a zero total produces the documented equal-weight fallback, and enabling one scenario does not mutate the underlying baseline arrays.

Sentiment remains a predefined signal with no source or NLP process, so only code-path behavior—not sentiment validity—can currently be evaluated.

== Performance Evaluation
No ETL execution time, database load time, query latency, or dashboard memory measurement is committed. After integration, collect repeatable measurements on a documented machine and dataset size. Record cold and warm application startup, ingestion duration, representative query latency, dashboard interaction latency, and peak memory; report sample count and median/p95 rather than a single best run. Until those measurements exist, no performance claim is made.

== Business KPI Evaluation
The prototype supports theme discovery and comparison but does not prove campaign reach, spend efficiency, or conversion improvement. Evaluate decision speed by measuring the time marketing users need to produce a brief with and without the dashboard. Evaluate recommendation relevance through blinded expert ratings and, later, campaign outcomes such as click-through rate, booking conversion, and cost per acquisition. A controlled comparison or A/B test is required before attributing business improvement to the system.

== Limitations
- External data sources are not integrated live.
- PostgreSQL is not implemented in the repository.
- Spark ETL is not operational.
- Theme data and 20-week weather/trend sequences are predefined.
- Sentiment and recommendation data are illustrative.
- No real campaign conversion data is available.
- No formal usability or accessibility tests are committed.
- Authentication and multi-user management are absent.

= Conclusion
== Project Summary
This project addresses the need for structured, data-supported tourism campaign decisions in Đà Lạt. It proposes a four-layer DW-DSS, a dimensional analytical model, and an interactive Qt/QML application.

== Achievements
- Defined the OTA marketing problem and stakeholder requirements.
- Designed a classical two-level architecture.
- Designed a logical star schema.
- Developed the seasonal, momentary, sentiment, weather, and composite scoring approach.
- Implemented an interactive QML dashboard prototype.
- Implemented top recommendations, trend exploration, signal comparison, simulations, theme and event management, weight settings, and campaign briefs.

== Contributions
*Business contribution:* Provides a repeatable method for theme and segment decisions.

*Technical contribution:* Demonstrates separation of sources, processing, storage, and decision support.

*Practical contribution:* Offers a user-facing interface for comparing campaign scenarios.

== Limitations and Future Development
Future work should complete Spark ETL, add PostgreSQL schema and data loading, integrate live sources, automate ingestion, improve sentiment analysis, validate the ranking model, and use real campaign conversion outcomes.

Other improvements include web or cloud deployment, authentication, scheduled refreshes, broader historical coverage, formal usability testing, audit logging, and rollback or data-quality alerts.

== Final Remarks
Data warehousing and decision support can improve the speed and transparency of tourism marketing decisions. The current prototype demonstrates the intended workflow, while live data integration and experimental validation remain essential for operational use.

#heading(level: 1, numbering: none)[References]
+ [1] R. Kimball and M. Ross, *The Data Warehouse Toolkit: The Definitive Guide to Dimensional Modeling*. 3rd ed. Wiley, 2013.
+ [2] W. H. Inmon, *Building the Data Warehouse*. 4th ed. Wiley, 2005.
+ [3] E. Turban, R. Sharda, and D. Delen, *Decision Support and Business Intelligence Systems*. 10th ed. Pearson, 2014.
+ [4] Apache Software Foundation, “Apache Spark documentation,” https://spark.apache.org/docs/latest/.
+ [5] Scala Contributors, “Scala 3 documentation,” https://docs.scala-lang.org/.
+ [6] The PostgreSQL Global Development Group, “PostgreSQL documentation,” https://www.postgresql.org/docs/.
+ [7] Google, “Google Trends Help,” https://support.google.com/trends/.
+ [8] Open-Meteo, “Weather API documentation,” https://open-meteo.com/en/docs.
+ [9] The Qt Project, “Qt documentation,” https://doc.qt.io/.
+ [10] The Qt Project, “QML applications,” https://doc.qt.io/qt-6/qmlapplications.html.

#heading(level: 1, numbering: none)[Appendix 1. Teamwork Report]
#heading(level: 2, numbering: none)[1.1 Team Member Information]
#table(
  columns: (10mm, 42mm, 28mm, 56mm, 22mm),
  inset: 5pt,
  table.header[*No.*][*Full Name*][*Student ID*][*Documented Presentation Sections*][*Workload*],
  [1], [Lê Nguyễn Gia Bảo], [2210216], [Sections 1–2], [To confirm],
  [2], [Phan Quang Minh], [2252486], [Sections 7–8], [To confirm],
  [3], [Trương Xuân Sang], [2353045], [Sections 3–4], [To confirm],
  [4], [Nguyễn Tấn Hưng], [2352439], [Sections 5–6], [To confirm],
  [5], [Đỗ Thái Phong], [2352903], [Sections 9–10], [To confirm],
)
The source presentation documents speaking-section assignments, not implementation workload. The percentages and individual technical contributions must be confirmed by the team rather than inferred from presentation roles.

#heading(level: 2, numbering: none)[1.2 Task Distribution]
The project work spans business analysis, data-source review, dimensional design, analytical scoring, QML implementation, testing, report preparation, and presentation. The repository confirms the design artifacts and QML prototype, but does not provide authoritative task-allocation records for individual members.

#heading(level: 2, numbering: none)[1.3 Collaboration and Coordination]
The shared repository provides a common place for source, diagrams, and documentation. For final submission, the team should summarize the actual coordination cadence, communication channel, issue tracking method, and integration process used; these details are not documented in the available project files.

#heading(level: 2, numbering: none)[1.4 Individual Contributions]
The documented presentation assignments are listed above. A final contribution statement should be validated against each member's implementation work, commit history, design contributions, and report edits before submission.

#heading(level: 1, numbering: none)[Appendix 2. Detailed Database Schema]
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

#heading(level: 1, numbering: none)[Appendix 3. System Architecture Diagrams]
#figure(
  image("images/arch_4layer_2level_dalat_dss-Classical Two-Level ETL DW Architecture.png", width: 100%),
  caption: [Four-layer architecture and source-to-front-end data flow.]
)

The source-to-front-end data flow is: source systems → ETL staging → PostgreSQL warehouse → QML application. Component interaction proceeds from the store to trend, matrix, recommendation, simulation, and campaign brief components.

#heading(level: 1, numbering: none)[Appendix 4. Analytical Model and Mathematical Formulas]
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

#heading(level: 1, numbering: none)[Appendix 5. Application Screenshots]
The repository does not contain screenshots of the running QML application. To avoid presenting mockups as captured evidence, no UI image is included here. For a final submission, capture the dashboard, trend explorer, signal matrix, ranked recommendations, simulation dock, theme and event management, settings, and campaign brief from the same application run, and include the selected segment, window, and active scenario in each caption.

#heading(level: 1, numbering: none)[Appendix 6. Testing Documentation]
The current MUnit suite contains one example assertion and does not test project behavior. A focused future test set should include:

+ *Weight normalization:* balanced, viral, and safe presets each sum to 1; a total at or below 0.0001 produces four equal fallback weights.
+ *Score calculation:* known component inputs produce the expected weighted score and clamp at the boundaries.
+ *Scenario isolation:* rain, cold, holiday, and viral changes affect the intended signals without mutating baseline arrays.
+ *Freshness classification:* deltas at, above, and below the ±0.025 thresholds map to rising, peak, or cooling.
+ *Filtering and ordering:* inactive themes are excluded, segment filters are applied, and results sort descending by score.
+ *Backup selection:* the first eligible indoor theme is chosen, with the documented fallback when none exists.

UI tests should additionally verify range controls, language changes, add/edit/enable actions, brief generation, copy feedback, and reset behavior. These are recommended cases, not tests already run.

#heading(level: 1, numbering: none)[Appendix 7. ETL Implementation Details]
No extraction scripts, transformation routines, loading scripts, or logging configuration are committed. A production ETL run should preserve source provenance and batch identifiers, validate schema and date coverage, quarantine invalid rows with reasons, deduplicate at the declared grain, and load dimensions before facts. Credentials should be provided through a secret manager or environment configuration and must not be stored in source files. Retries should be idempotent, with clear success/failure counts and a recoverable batch state.

#heading(level: 1, numbering: none)[Appendix 8. SQL Scripts]
No PostgreSQL DDL or DML is committed. The following is an illustrative schema fragment for the report's conceptual grain, not an implemented migration. It must be reconciled with the detailed schema drawing (which names the fact `fact_theme_signal`) before use.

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

#heading(level: 1, numbering: none)[Appendix 9. Dataset Description]
#table(
  columns: (32mm, 42mm, 38mm, 1fr),
  inset: 6pt,
  table.header[*Source*][*Intended use*][*Current status*][*Limitations to record*],
  [Google Trends], [Search interest by theme keyword and time], [Not connected; demo arrays used], [Relative index, keyword ambiguity, geographic and temporal coverage],
  [Open-Meteo], [Temperature and precipitation by date], [Not connected; demo weather values used], [Location, units, forecast/historical distinction, missing periods],
  [Kaggle], [Supplementary tourism or review data], [Dataset not selected], [License, provenance, coverage, freshness, schema, and sampling bias],
)

No final dataset has been ingested; record counts, collection periods, and measured completeness are therefore not reported.

#heading(level: 1, numbering: none)[Appendix 10. Additional Materials]
- Project architecture: `docs/arch_4layer_2level_dalat_dss.drawio`
- Logical star schema: `docs/star_schema_dalat_dss.drawio`
- Presentation outline: `docs/presentation.mdx`
- QML application: `ui/`
- Scala build: `build.sbt` and `src/main/scala/Main.scala`
