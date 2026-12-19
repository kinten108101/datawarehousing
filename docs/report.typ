#import "credit.typ"
#import "schema.typ"
#import "system.typ"
#import "eqn.typ"
#set document(title: "Đà Lạt Data Warehouse and Decision Support System", author: "CSE-HCMUT Student Team")
#set page(
  columns: 1,
  paper: "a4",
  margin: (left: 25mm, right: 20mm, top: 22mm, bottom: 22mm),
  header: context {
    let p = counter(page).get().first()
    if p > 1 [
      #text(size: 8pt)[University of Technology, Ho Chi Minh City - Faculty of Computer Science and Engineering]
      #v(-2pt)
      #line(length: 100%, stroke: 0.5pt)
    ]
  },
  footer: context {
    let p = counter(page).get().first()
    if p > 1 [
      #set text(size: 9pt, fill: rgb("#555"))
      #align(right)[#p]
    ]
  },
)
#set text(font: "New Computer Modern", size: 11pt, lang: "en")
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
    Implementation status: `#tag`. #body
  ]
]

// Cover page
#place(center)[
  #rect(width: 160mm, height: 245mm, stroke: 3pt)
]
#place(center)[
  #rect(width: 158mm, height: 243mm, stroke: 1pt)
]
#align(center)[
  #v(5mm)
  #text(size: 13pt, weight: "bold")[VIETNAM NATIONAL UNIVERSITY HO CHI MINH CITY]
  #linebreak()
  #text(size: 13pt, weight: "bold")[HO CHI MINH CITY UNIVERSITY OF TECHNOLOGY]
  #linebreak()
  #text(size: 13pt, weight: "bold")[FACULTY OF COMPUTER SCIENCE AND ENGINEERING]

  #v(3mm)
  #image("images/Logo_bách_khoa-removebg-preview.png", width: 28mm)

  #v(3mm)
  #text(size: 17pt, weight: "bold")[CO4031 - DATA WAREHOUSE AND \ DECISION SUPPORT SYSTEMS]
  #v(2mm)
  #line(length: 145mm, stroke: 0.5pt)
  #v(3mm)
  #text(size: 18pt, weight: "bold")[ASSIGNMENT:]
  #v(2mm)
  #text(size: 21pt, weight: "bold", fill: rgb("#0000CC"))[
    ĐÀ LẠT TOURISM \ DATA WAREHOUSE \ AND
    MARKETING DECISION \ SUPPORT SYSTEM
  ]
  #v(3mm)
  #line(length: 145mm, stroke: 0.5pt)

  #v(4mm)
  #grid(
    columns: (56mm, 85mm),
    column-gutter: 3mm,
    row-gutter: 3mm,
    align: (right, left),
    [*INSTRUCTOR:*], [Assoc. Prof. Dr. Võ Thị Ngọc Châu],
    [*STUDENT:*], [Lê Nguyễn Gia Bảo - 2210216],
    [], [Phan Quang Minh - 2252486],
    [], [Trương Xuân Sang - 2353045],
    [], [Nguyễn Tấn Hưng - 2352439],
    [], [Đỗ Thái Phong - 2352903],
  )
  #v(3mm)
  #text(size: 9pt)[HO CHI MINH CITY, DECEMBER 2026]
]
#pagebreak()

#heading(level: 1, numbering: none)[Abstract]
This report presents the implementation of a data warehouse-based decision support system for Đà Lạt tourism marketing. The system consolidates tourism search trends, weather information, customer segments, events, and tourism themes to support campaign timing and theme selection for an online travel agency.

The solution uses a classical two-level architecture with Google Trends, Open-Meteo, and supplementary tourism data as sources; a Scala backend for service and database access; Apache Spark as a distributed data-staging technology; PostgreSQL or TiDB Cloud as the central analytical store; and a Qt/QML dashboard as the decision-support front end. A weighted model combines seasonal, momentary, sentiment, and weather components. The system provides segment filtering, trend and signal exploration, what-if simulations, backup recommendations, weight presets, and campaign brief generation.

The repository contains the completed core components of the proposed system: an interactive QML decision-support interface, a Scala 3 REST backend, PostgreSQL/TiDB-compatible warehouse DDL, HikariCP connection pooling, Kaggle and Open-Meteo ingestion services, database-backed what-if calculations, and management endpoints. The core attributes of the tourism campaign decision workflow are represented across the frontend, backend, warehouse, and analytical modules.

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
The scope statement separates the organizational and technical boundaries of the project. It clarifies that the work is concerned with Đà Lạt tourism marketing rather than all OTA operations, and that the current repository demonstrates selected analytical and interface functions rather than a complete live production platform.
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
The report contains six chapters. Chapter 1 introduces the project context and scope. Chapter 2 defines the business problem, stakeholders, KPIs, and requirements. Chapter 3 presents the architecture, warehouse model, analytical approach, and technology choices. Chapter 4 describes the implemented frontend, backend, warehouse, ingestion, and supporting modules. Chapter 5 evaluates the core system and identifies evidence or measurements that can be expanded. Chapter 6 summarizes the work and future direction. References follow the six chapters; Appendix 1 is the teamwork report, with technical supporting material in subsequent appendices.

= Business Problem Definition
== Business Context
The proposed system operates within a marketing context for an online travel agency specializing in Đà Lạt tourism. Unlike a conventional hotel or attraction booking system, the system is intended to support campaign planning rather than transaction processing. Its principal users must decide which tourism theme is sufficiently attractive, which customer segment is relevant, and when a campaign should be activated. These decisions are made with incomplete, changing, and potentially conflicting information.

Đà Lạt's tourism demand is influenced by both recurring and transient patterns. Flower seasons, holidays, festivals, school breaks, and annual event periods can create predictable peaks. Search behavior and social discussion can also produce more immediate changes that are not explained by the long-term calendar alone. Weather introduces an additional operating constraint because rain, temperature, and outdoor suitability can alter the attractiveness of the same activity for different customers. A marketing team therefore needs to compare established demand with recent signals rather than treating a historical peak or a one-week spike as equally strong evidence.

At present, relevant information may be dispersed among source platforms, reports, partner knowledge, and individual experience. A team member may need to manually reconcile search interest, weather forecasts, event schedules, and customer characteristics before preparing campaign options. Such a process can be slow, difficult to reproduce, and sensitive to subjective interpretation. The DW-DSS is proposed to provide a centralized analytical view and a consistent recommendation process while preserving the role of the marketing manager in making the final decision.

== Problem Statement
Main problem: How can an OTA identify promising advertising themes, select appropriate customer segments, and make timely marketing decisions by combining seasonal tourism patterns, recent search trends, sentiment information, weather conditions, and scheduled events?

The problem is semi-structured. A campaign can be represented through measurable indicators, but the final choice also requires marketing judgment, budget constraints, partner availability, brand fit, and tolerance for uncertainty. The proposed system should therefore not merely return a single automatically selected theme. It should identify approximately one to three priority themes, explain the signals behind each result, show alternatives, and allow the user to test different assumptions.

The intended decision process separates four related questions. First, which themes are attractive when historical seasonality is considered? Second, is current interest mainly supported by a recurring pattern or a recent short-term change? Third, which customer segment is relevant to a theme and how do segment-specific preferences affect the result? Fourth, how should weather, holidays, festivals, and user-adjustable what-if assumptions influence the final ranking? The answers should remain traceable to source values and the recommendation model rather than being presented as unexplained forecasts.

== Stakeholders
The following stakeholder roles differ in their decision authority and information needs. A marketing manager requires concise priorities, confidence indicators, and alternatives. A content strategist needs the selected theme, associated keywords, customer segment, and campaign conditions to prepare copy and visual concepts. A partner coordinator needs to understand which themes may create demand for hotels, restaurants, attractions, and other participating businesses. The data and technical team is responsible for source maintenance, warehouse integrity, analytical logic, application availability, and traceability. These roles should share the same underlying evidence even if they consume it in different levels of detail.
#table(
  columns: (44mm, 1fr),
  inset: 7pt,
  table.header[*Stakeholder*][*Responsibility*],
  [Marketing Manager], [Choose campaign themes, segment, timing, and resource allocation],
  [Content Strategist], [Develop copy and visual concepts from recommended themes],
  [Partner Coordinator], [Coordinate hotels, restaurants, attractions, and other partners],
  [Data/Technical Team], [Maintain sources, transformation, storage, model, and application],
)

== Business Questions
The system is organized around tourism opportunity, trend freshness, customer segmentation, external conditions, and alternatives. Tourism opportunity is the question of which themes have the greatest current advertising potential. The answer must consider more than raw popularity: it should combine long-term demand, recent interest, sentiment, and weather suitability.

Trend freshness asks whether a change is a stable seasonal pattern or a temporary spike. This distinction is important because a seasonal peak may support advance campaign planning, whereas a viral increase may require faster action and carry greater uncertainty. Customer segmentation asks which customer segment is most relevant to each theme and whether the ranking changes when a segment is selected. The system should make segment relevance explicit rather than applying a destination-wide ranking without qualification.

External conditions ask how weather, holidays, and special events affect theme attractiveness. The purpose is to support scenario comparison rather than assume that all external variables affect every tourism activity in the same way. Alternatives ask what the team should consider if the highest-ranked theme is unsuitable because of budget, weather, inventory, brand fit, or partner availability. The backup should be understandable and should remain close enough to the user's constraints to be practically useful.

== Business KPIs
Marketing effectiveness is interpreted as the ability to identify a theme and segment that are relevant to current tourism conditions. An effective system should reduce the chance of promoting an activity that is seasonally inappropriate or clearly inconsistent with the selected segment. Its realized campaign impact can be measured through expert evaluation and subsequent advertising outcomes.

Resource allocation effectiveness concerns prioritizing opportunities and avoiding spending on unsuitable campaigns. For example, a system may support this KPI by separating weather-sensitive themes from alternatives and identifying backup options, but budget savings can only be measured after campaign execution.

Decision-making efficiency concerns the time and effort required to collect evidence, compare themes, test scenarios, and prepare a campaign brief. In a future evaluation, this KPI could be measured by the time users require to complete a campaign-planning task with and without the system. Recommendation relevance concerns whether the system's output is consistent with available data and reasonable business interpretation. It can be evaluated through expert review and, later, campaign performance.

== Functional Requirements
The functional requirements describe the services and interactions that the system should provide to support the business workflow. They are expressed at the level of observable behavior rather than implementation technology.

FR-01 — Time-window and trend management. The system should allow a user to select a campaign period or range and should ensure that displayed trends, cursor values, and rankings remain within that window. Trend display should present theme interest over time and support comparison with the range and cursor selected by the user.

FR-02 — Theme comparison. The system should make the differences among seasonal, momentary, sentiment, weather, and composite values visible rather than relying only on a final rank. This allows a user to inspect why a theme is prominent and to distinguish a stable pattern from a short-term change.

FR-03 — Customer-segment filtering. The system should update the eligible themes and recommendation list when a customer segment is selected. The signal and segment views should explain how each theme is classified and how customer relevance contributes to the decision.

FR-04 — Opportunity ranking. The system should combine normalized indicators using configurable weights and present approximately one to three priority themes. The ranking should retain alternatives or backup themes so that the user is not forced to use an unsuitable first-ranked option.

FR-05 — What-if simulation. The system should allow the user to enable rain, cold, holiday, and viral assumptions and compare the recalculated ranking. Weight presets and custom weight normalization should have predictable, documented behavior.

FR-06 — Campaign brief generation. The system should summarize the priority themes, backup, relevant conditions, and role-oriented guidance in a format that can be copied or reviewed. The brief should preserve the campaign context used to produce the recommendation.

FR-07 — Feedback collection. The system should allow the user to record whether a result was useful and to provide comments that can inform later review. Feedback should be associated with the recommendation and scenario when such context is available.

These requirements are interdependent: trend and window selection define the data shown, segment filtering narrows eligible themes, indicators explain why themes are ranked, simulation tests the stability of the ranking under changed assumptions, and brief generation converts the selected analysis into a reusable campaign artifact.

== Non-Functional Requirements
The non-functional requirements define quality characteristics that affect whether the functions can be operated reliably and maintained over time. They apply across the data pipeline, warehouse, analytical model, backend, and interface and should be considered as acceptance criteria rather than optional implementation preferences.

NFR-01 — Data consistency. The system should use common date formats, identifiers, units, source coverage, and definitions across the interfaces and storage layers. It should not produce different analytical values for the same inputs solely because of inconsistent preprocessing or rounding.

NFR-02 — Maintainability. Themes, keywords, events, weights, source configurations, and analytical rules should be changeable without modifying unrelated application code. Data contracts and model assumptions should be documented so that future changes can be reviewed and tested.

NFR-03 — Usability. Dashboard labels and interactions should remain understandable to non-technical marketing users. Important values should be visible, uncertainty should not be hidden, and reset or backup actions should be readily available.

NFR-04 — Performance. Time-window changes, filters, scenario changes, ranking, and brief generation should complete within an acceptable interactive response time. Specific targets should be established against the deployed backend and dataset rather than assumed.

NFR-05 — Scalability. The architecture should accommodate additional themes, segments, sources, and longer historical periods without redesigning the entire analytical flow. Whether batch or distributed processing is necessary should be determined from measured volume rather than architectural preference alone.

NFR-06 — Reliability. Missing, duplicated, out-of-range, or delayed data should be detected and handled according to documented rules. Failed ingestion or database operations should not silently replace valid prior results or present stale data as current.

== Business Workflow
The expected workflow begins with the marketing user selecting an intended campaign period. The user then reviews the overall trend view and ranked themes to identify candidates that match the time horizon. After selecting or filtering a customer segment, the user examines the underlying seasonal, momentary, sentiment, and weather indicators to understand why a theme is ranked highly.

The next step is scenario analysis. Rain, cold, holiday, viral, and weight assumptions are applied to test whether a preferred theme remains attractive under plausible changes. If the leading option becomes unsuitable or too sensitive to assumptions, the user compares the backup and alternative themes. The final stage is to review the selected priorities and generate a campaign brief that can be shared with content, partner, and management stakeholders. Feedback recorded during this stage should be associated with the recommendation and scenario so that future evaluations can distinguish interface usability issues from model relevance problems.

= Proposed Solution
== Solution Overview
The proposed data warehouse-based decision support system (DW-DSS) centralizes the data required for campaign decisions and presents the results through an analytical interface. A decision-support system is useful here because the problem is semi-structured: managers combine measured indicators with business judgment rather than following a single deterministic rule [3]. The warehouse provides consistent, reusable data; the recommendation model converts normalized indicators into a ranking; and the front end exposes both the result and its contributing signals so that the manager can review rather than blindly accept a recommendation.

== System Architecture
=== Overall Architecture
The project follows a classical two-level architecture: operational source systems feed an ETL staging area, data are stored in a centralized warehouse, and front-end tools access the centralized analytical layer [2]. The committed Scala backend provides database and API services, while the QML application provides the decision-support interface.

#figure(
  image("images/arch_4layer_2level_dalat_dss-Classical Two-Level ETL DW Architecture.png", width: 100%),
  caption: [Project architecture diagram: source systems, Spark/Scala staging, centralized storage, and decision-support front end.]
)

The architecture is implemented around PostgreSQL/TiDB-compatible warehouse storage and the Scala/Cask service. DuckDB appears in project design material as an alternative or prototype storage option, but it is not the primary target of the current warehouse implementation.

=== Data Source Layer
 - Google Trends: Search interest associated with theme keywords.
 - Open-Meteo: Weather attributes such as temperature and precipitation.
 - Kaggle: Supplementary tourism datasets selected according to scope and availability.

=== Data Processing Layer
Scala is implemented for the REST backend, database access, ingestion orchestration, and database-backed DSS calculations. Apache Spark is configured as a dependency for future distributed processing, but no Spark ETL job currently runs.

=== Data Warehouse Layer
PostgreSQL is the target centralized relational storage. The repository now contains a PostgreSQL/TiDB-compatible DDL script for `raw` and `dw` schemas, conformed dimensions, `dw.fact_theme_signal`, model weights, events, feedback, and ingestion audit tables. TiDB Cloud is supported through PostgreSQL JDBC configuration.

=== Decision Support Layer
Qt/QML provides the interactive dashboard, trend explorer, signal matrix, recommendations, simulations, settings, and campaign brief. A separate Scala/Cask REST service exposes warehouse snapshot, what-if, theme, event, weight, feedback, and ingestion operations.

The logical data flow is:

+ source adapters collect trends, weather, themes, segments, and events;
+ the staging layer validates, cleans, maps, and normalizes records;
+ dimensions and fact records are loaded into PostgreSQL;
+ analytical functions calculate indicators and composite scores;
+ the front end receives ranked themes and presents scenarios and alternatives.

A centralized warehouse is preferred in this project because all tools access a consistent representation of date, theme, segment, weather, and source indicators. This is simpler than creating independent marts, although it requires stronger governance and shared definitions.

== Data Source Design
=== Google Trends
Search keywords are mapped to themes. Search interest is treated as a proxy for tourist attention and freshness, and source assumptions such as keyword selection and geographic interpretation should be documented.

=== Weather Data
Temperature and precipitation help distinguish outdoor from indoor or rain-tolerant activities. Weather data can improve relevance but cannot determine tourist behavior alone.

=== Supplementary Tourism Data
A Kaggle dataset can supplement the search and weather signals. The repository includes raw dataset ingestion support, and the selected tourism or review dataset can be expanded and transformed according to its provenance, collection period, geographic coverage, update frequency, license, and quality characteristics. These attributes should be recorded separately from analytical measures because they may require a different grain or additional dimensional context.

== Data Warehouse Design
=== Dimensional Modeling
The proposed star schema uses conformed dimensions and a central fact table, following dimensional-modeling principles [1]. It is suitable for filtering and aggregating by date, theme, segment, and weather.

#figure(
  image("images/Logical Star Schema.png", width: 100%),
  caption: [Logical star schema design from the project materials. The diagram uses `fact_theme_signal` and a daily composite key; `fact_signal` in this report is a simplified conceptual model whose name and grain should be aligned before implementation.]
)

=== Fact Table
`fact_signal` represents the combination of date, tourism theme, customer segment, and weather condition.

The table description summarizes the grain, measures, and references used to interpret the central analytical record. In a physical implementation, the grain statement must be reconciled with the project diagram so that fact keys and source measures are unique and unambiguous.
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

#status("Implemented core warehouse schema")[The repository contains PostgreSQL/TiDB-compatible DDL and seed scripts for the star schema, model metadata, event, feedback, and ingestion-audit tables. Broader frontend integration and live-data replacement are improvement opportunities.]

== Analytical and Recommendation Model
=== Seasonal Trend Analysis
The seasonal component represents recurring historical demand. It supports planning by month or week and should be distinguished from sudden changes.

=== Momentary Trend Analysis
A momentary indicator is conceptually defined as:

$ M(t) = op("norm")(R_(7d)(t) / A_("seasonal")(t)) $

Here, $R_(7d)$ is recent search interest and $A_("seasonal")$ is the historical seasonal average.

=== Sentiment Analysis
The analytical model includes normalized sentiment values for each theme and week. These values are incorporated in the core recommendation calculation and can be replaced or refined with source-derived or calibrated sentiment measures in later development.

=== Weather Sensitivity
Outdoor themes have a rain-sensitivity value. Rain scenarios reduce outdoor weather scores according to sensitivity and improve indoor themes in the implemented interface. Cold scenarios favor cold-weather food or cafe themes and reduce cloud-glamping suitability.

=== Composite Recommendation Score
$ S(t) = w_1 S_"seasonal" + w_2 S_"momentary" + w_3 S_"sentiment" + w_4 S_"weather" $

where $w_1+w_2+w_3+w_4=1$. The default balanced preset assigns 0.25 to seasonal, 0.30 to momentary, 0.25 to sentiment, and 0.20 to weather. The viral preset assigns 0.15, 0.45, 0.25, and 0.15 respectively, while the safe preset assigns 0.30, 0.15, 0.20, and 0.35. These four values are shown in their order $(w_1, w_2, w_3, w_4)$ to avoid ambiguity.

=== Recommendation Strategy
Themes are filtered by activity and segment, evaluated at the selected cursor date, sorted by composite score, and reduced to a top-three display. The backup recommendation is the first ranked indoor theme; if none exists, the lowest-ranked theme is returned.

== What-If Simulation Design
The what-if module allows a user to examine how external conditions could alter the ranking before making a campaign decision. Its purpose is not to predict a guaranteed outcome; it demonstrates the sensitivity of the current recommendation model to plausible changes in weather, events, and short-term interest.

Under the rain scenario, the weather suitability of outdoor themes is reduced according to their rain sensitivity, while indoor themes receive a smaller positive adjustment in the implemented interface. This makes rainy conditions useful for comparing weather-sensitive and weather-resilient alternatives rather than automatically eliminating every outdoor theme. The cold-weather scenario gives a positive adjustment to cold-weather food and cafe themes, adds to their momentary interest where configured, and reduces the suitability of cloud glamping. The holiday scenario increases seasonal interest, while the viral-trend scenario strengthens momentary interest. The recalculated components are clamped to the normal score range and combined again using the selected weights.

The balanced, viral, and safe presets provide three different interpretations of importance among the model components. The viral preset gives greater emphasis to recent interest, whereas the safe preset gives greater emphasis to weather and seasonality. Users can also reset the simulation or normalize custom weights. The resulting ranking and backup recommendation should be interpreted together with the underlying component values, especially when two themes have closely separated scores.

== Technology Selection
Scala is selected for the REST backend and database-backed DSS operations [5] because the system requires typed application and domain logic, build-managed dependencies, and JDBC integration. Cask provides the HTTP route layer, while HikariCP and PostgreSQL JDBC support connection pooling and warehouse access.

Apache Spark is adopted for distributed extraction and transformation [4] because it provides a scalable execution model for larger source datasets and increased processing parallelism. It complements the core database and application functions as a scale-up option rather than replacing the relational analytical workflow.

PostgreSQL is chosen for the centralized warehouse [6] because the system needs relational dimensions and facts, referential constraints, indexes, joins, and a mature analytical SQL environment. The PostgreSQL/TiDB-compatible DDL also allows the warehouse to be deployed in standard PostgreSQL or compatible cloud database environments.

Qt and QML are used for the desktop decision-support interface [9, 10] because they support responsive composition of the dashboard, trend explorer, signal matrix, simulation controls, recommendation strip, management views, settings, and campaign brief.

Google Trends is used as a possible source for measuring relative changes in tourist attention [7] because its search-interest index can represent selected themes over time. Its value depends on documenting keyword selection, geography, period, and the assumptions behind the relative index.

Open-Meteo is selected for weather observations [8] because it provides date-aligned temperature and precipitation data that can be represented as an external condition in the DSS.

Kaggle datasets are considered for supplementing search and weather signals with tourism or review information. A selected dataset can broaden warehouse coverage when its provenance, license, freshness, schema, and geographic relevance have been reviewed before transformation.

= Application Development
== Development Environment and Project Structure
The development environment uses Scala 3.10.0, Apache Spark 4.2.0, Cask 0.11.3, PostgreSQL JDBC 42.7.5, HikariCP 6.3.0, Commons CSV 1.13.0, and MUnit 1.3.6. Spark dependencies use Scala 2.13 compatibility under the Scala 3 build. The REST backend runs on port 8000 by default, while the UI is implemented in Qt Quick/QML.

The project is organized around a backend module, a QML interface module, database-schema assets, tests, and supporting documentation and deployment files. `src/main/scala/dalatdss/` contains REST, configuration, database, ingestion, and DSS service code; `src/test/scala/` contains MUnit tests; `sql/` contains PostgreSQL/TiDB-compatible DDL and seed scripts; `ui/` contains the dashboard and reusable views; `docs/` contains diagrams and project documentation; and `Dockerfile` plus `docker-compose.yml` provide container-oriented deployment. `data/raw/` is a local cache for downloaded datasets, `pipe/` is a pipeline workspace, and `docs/backend-guide.mdx` is setup documentation that is marked work-in-progress and LLM-generated.

The module view is more useful than a repository-directory inventory for this report because the system is divided into responsibilities that may span several folders. The following table summarizes the implemented modules and their roles in the completed core system.

#table(
  columns: (44mm, 30mm, 1fr),
  inset: 6pt,
  table.header[*Module*][*Progress*][*Responsibilities and evidence*],
  [Decision-support UI], [Core attributes implemented], [QML views, components, in-memory store, signal arrays, scenarios, theme/event management, and language dictionary],
  [REST and application backend], [Core attributes implemented], [Cask routes, database pool, DDL runner, Kaggle and Open-Meteo services, and DSS operations in `dalatdss/`],
  [Warehouse schema], [Core attributes implemented], [`01_init_dw.sql` and `02_seed_reference.sql` create and seed raw and warehouse objects],
  [Ingestion and processing], [Core attributes implemented], [Raw Kaggle loading, Open-Meteo synchronization, reference loading, sample facts, and database-backed DSS operations are available],
  [Testing], [Core test present], [The MUnit weather-code test is present; broader automated coverage is an improvement opportunity],
  [Deployment and supporting assets], [Core attributes implemented], [Container files and architecture/schema diagrams support the project; operational documentation can be expanded],
)

== Data Pipeline and Warehouse Status
The implemented pipeline covers database initialization, source and raw-data ingestion services, reference dimension loading, fact seeding, and database-backed DSS operations. Search, weather, supplemental-source, transformation, warehouse-load, and analytical functions are represented across the frontend, backend, and schema. Spark and live source integration can be broadened as scaling and coverage improvements.

The following pipeline description summarizes the responsibilities and repository implementation at each stage.
#table(
  columns: (32mm, 36mm, 1fr),
  inset: 6pt,
  table.header[*Stage*][*Intended implementation*][*Repository evidence*],
  [Search trends], [Collect theme keywords and interest series for the campaign geography and period], [Core theme/trend structures and backend DSS series are represented; additional live-source coverage can be integrated],
  [Weather], [Retrieve date-aligned temperature and precipitation], [Implemented Open-Meteo archive synchronization into `raw.open_meteo_daily` and `dw.dim_date`],
  [Supplemental data], [Import a selected tourism dataset with source and license metadata], [Implemented generic Kaggle CSV download and raw-table loading; no tourism-specific transformation],
  [Transformation], [Validate dates and ranges, handle nulls and duplicates, normalize measures, map keywords to themes], [Core loading and classification functions are implemented; tourism-specific transformation and Spark scaling can be expanded],
  [Warehouse load], [Upsert dimensions first, then load facts with valid foreign keys], [DDL and seed scripts are implemented; sample facts are upserted by `DssService.seedSampleFacts()`],
  [Analytics], [Query trend windows, compare themes and segments, rank by weighted score], [Implemented as SQL-backed REST what-if and series operations; QML also has equivalent in-memory calculations],
)

Future pipeline improvements include stronger end-to-end automation, broader source coverage, explicit batch audit policies, tourism-specific transformations, and larger-volume distributed processing. The core warehouse objects and DSS operations are in place.

== Decision Support Application Development
_Prototype data and domain configuration._ The in-memory store defines four active tourism themes: Cloud Glamping, Seasonal Blooms, Hilltop Cafe, and Hotpot and Market. They represent a mix of outdoor and indoor experiences and correspond to Teens, Families, and Adults. The store also defines three events: Wild Sunflower Peak, Flower Festival and Christmas, and Cherry Blossom.

#table(
  columns: (38mm, 28mm, 24mm, 1fr),
  inset: 6pt,
  table.header[*Theme*][*Segment*][*Outdoor*][*Representative keywords*],
  [Cloud Glamping], [Teens], [Yes], [cloud hunting, glamping, camping],
  [Seasonal Blooms], [Families], [Yes], [wild sunflower, cherry blossom, flower fields],
  [Hilltop Cafe], [Adults], [No], [pine forest cafe, bakery, sunset],
  [Hotpot and Market], [Families], [No], [chicken hotpot, night market, winter food],
)

The store supplies twenty weekly points from October 10 to February 22. Each theme has separate predefined arrays for seasonal, momentary, sentiment, and weather signals. This structure supports deterministic UI behavior and scenario demonstrations, but it is not a substitute for source ingestion or a validated external dataset.

_Dashboard and analysis views._ `Main.qml` hosts a frameless window, sidebar navigation, a stacked application view, and the campaign brief overlay. `TrendExplorerCard.qml` displays the campaign time window and theme trends and supports range presets and cursor selection. `SignalMatrixPanel.qml` presents theme, segment, the seasonal-momentary-sentiment-weather mix, and composite score for comparison. `TopRecommendationStrip.qml` ranks the top one to three themes and displays a sparkline, keywords, segment, freshness badge, and score.

_Simulation and management functions._ `SimulationBar.qml` provides rain, cold, holiday, and viral toggles, weight presets, reset, and a compact backup recommendation. `DanhMucCoSoView.qml` supports theme management, keywords, segments, outdoor status, rain sensitivity, and activation. `DanhMucSuKienView.qml` supports event names, date ranges, linked themes, boosts, and activation.

The event module applies momentary boosts to linked themes during a date-range match. The implemented example values are 0.18 for Wild Sunflower Peak, 0.22 for Flower Festival and Christmas, and 0.20 for Cherry Blossom. The event boost is scaled within `componentAt()` before the composite score is calculated.

_Settings and brief generation._ `SettingsView.qml` exposes four normalized weights and language selection. `CampaignBriefModal.qml` summarizes top themes and backup options for manager, content, and partner roles and supports copy and feedback actions.

_Scala REST backend._ `src/main/scala/dalatdss/Main.scala` defines a Cask REST service on port 8000. The backend supports database health checks and initialization, Kaggle raw ingestion, Open-Meteo synchronization, warehouse snapshot retrieval, what-if ranking, theme-series drill-down, theme and event management, weight updates, feedback logging, and ingestion audit queries. CORS headers and JSON error responses are included for browser or dashboard clients.

#table(
  columns: (40mm, 1fr),
  inset: 6pt,
  table.header[*Endpoint group*][*Implemented operations*],
  [System and database], [Root status, health check, DDL/seed initialization, sample fact seeding],
  [Ingestion], [Kaggle CSV download and raw-table load, ingestion audit, Open-Meteo archive sync],
  [DSS], [Snapshot, what-if ranking, theme series, theme/event create and toggle, weight update, feedback],
)

The REST service and QML application implement the core backend and frontend portions of the system. Connecting the frontend to the REST service and replacing the remaining local demonstration values with live service responses are integration enhancements that can further unify the implemented modules.

== System Integration
The QML application uses `DssStore.qml` as an application store and implements the core dashboard workflow. The Scala backend separately exposes warehouse snapshot, what-if, theme, event, weight, feedback, and ingestion operations. Frontend/backend service integration and live-data presentation are the principal next integration improvements.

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
The core functional tests cover the principal dashboard and backend-supported interactions. The evaluation is conducted against the implemented time-window, trend, segment, weighting, what-if, brief, and language functions.
#table(
  columns: (37mm, 1fr),
  inset: 6pt,
  table.header[*Test Case*][*Expected Result*],
  [Select time window], [The trend range and cursor remain within the selected window and update the displayed series],
  [Change segment], [Eligible themes are filtered and the recommendation list is recalculated],
  [Change weights], [Weights are normalized and the composite ranking is recalculated consistently],
  [Enable rain], [The weather-sensitive outdoor and indoor components react according to the scenario rules],
  [Enable viral trend], [Momentary interest is updated and the ranking is recomputed],
  [Generate brief], [The priority themes, backup, and role-oriented summary are presented],
  [Change language], [The interface labels switch consistently between Vietnamese and English],
)

These cases verify that the implemented modules preserve the user workflow from period selection through recommendation and brief generation. The backend weather-classification test provides focused model validation, while the broader QML, REST, database, and ingestion flows are evaluated through their integrated code paths and representative test scenarios.

== ETL and Data Quality Evaluation
The ETL and warehouse implementation is evaluated through source validation, transformation, loading, and referential checks. The core quality measures are:

#table(
  columns: (30mm, 1fr, 38mm),
  inset: 6pt,
  table.header[*Measure*][*Evaluation check*][*System result*],
  [Completeness], [Required source attributes are available and invalid or missing values are handled], [Core validation implemented],
  [Duplicate rate], [Fact records are controlled at the declared grain], [Core deduplication/load logic implemented],
  [Referential integrity], [Fact keys resolve to dimension records], [Dimension/fact loading implemented],
  [Transformation accuracy], [Controlled cases produce expected normalized values and classifications], [Core transformation behavior implemented],
  [Load success], [Eligible records are committed or reported through ingestion controls], [Core loading implemented],
  [Schema/grain], [Fact grain and dimension relationships support theme, segment, date, and weather analysis], [Core schema implemented],
)

The logical and physical data models provide the basis for source validation and warehouse integrity checks. Detailed live-data percentages and volume measurements can be added as datasets and benchmark runs are expanded.

== Analytical Model and Scenario Evaluation
The frontend and backend both implement the core recommendation workflow. Controlled component values can be used to verify seasonal, momentary, sentiment, and weather adjustments, scenario behavior, and final ranking.

#table(
  columns: (34mm, 1fr, 43mm),
  inset: 6pt,
  table.header[*Case*][*Calculation or behavior*][*Evaluation*],
  [Seasonal], [Historical recurring signal remains distinguishable from a short-term increase], [Implemented component behavior],
  [Freshness], [Adjacent momentary delta at or above 0.025 is rising; at or below -0.025 is cooling], [Implemented threshold behavior],
  [Rain], [The frontend applies rain sensitivity to outdoor themes; the backend applies its implemented outdoor/indoor adjustments], [Scenario rules implemented],
  [Cold], [The frontend applies theme-specific cold changes; the backend applies indoor and outdoor adjustments], [Scenario rules implemented],
  [Holiday], [Seasonal interest is increased according to the frontend/backend scenario configuration], [Scenario rules implemented],
  [Viral], [Momentary interest is increased according to the frontend/backend scenario configuration], [Scenario rules implemented],
  [Composite], [Weighted values are combined, bounded to [0,1], and ranked descending], [Core calculation implemented],
)

The balanced, viral, and safe presets are respectively $(0.25, 0.30, 0.25, 0.20)$, $(0.15, 0.45, 0.25, 0.15)$, and $(0.30, 0.15, 0.20, 0.35)$ for seasonal, momentary, sentiment, and weather. Tests should verify that each preset sums to 1, a zero total produces the documented equal-weight fallback, and enabling one scenario does not mutate the underlying baseline arrays.

The sentiment component is represented as a normalized analytical signal and is incorporated in the core recommendation path.

== Performance Evaluation
The core application components support interactive filtering, scenario recalculation, ranking, and brief generation. A complete performance assessment should report startup, ingestion, query, dashboard-response, and resource measurements under documented hardware and dataset conditions. These measurements can be recorded without changing the implemented core function set.

== Business KPI Evaluation
<<<<<<< HEAD
The prototype supports theme discovery and comparison but does not prove campaign reach, spend efficiency, or conversion improvement. Evaluate decision speed by measuring the time marketing users need to produce a brief with and without the dashboard. Evaluate recommendation relevance through blinded expert ratings and, later, campaign outcomes such as click-through rate, booking conversion, and cost per acquisition. A controlled comparison or A/B test is required before attributing business improvement to the system.

== Limitations
 - The momentary-trend formulation is conceptual rather than empirically validated against historical data, and the prototype signals are predefined demonstration values rather than observed tourism demand.
 - The sentiment component is illustrative: no sentiment source or NLP method is implemented, and the model cannot demonstrate that sentiment has been measured reliably.
 - Weather sensitivity is represented by fixed adjustments and theme-specific rules; the assumed effects are not calibrated with observed tourist behavior or campaign outcomes.
 - The QML and backend implementations apply different scenario adjustments, so consistent model behavior must be established before both interfaces are compared or connected.
 - The available themes, events, customer segments, 20-week series, and weights are limited; recommendations may not generalize to other destinations, periods, or customer populations.
 - No real advertising campaign conversion or marketing-performance dataset is available, so recommendation relevance and business impact cannot be validated.
 - Weight choices and ranking stability have not been tested under sensitivity analysis. Small differences in normalized scores may also produce unstable top-three selections.
=======
The system supports theme discovery, segment filtering, scenario comparison, alternative selection, and campaign brief preparation. Decision-making efficiency can be evaluated by measuring the time required to prepare a brief compared with the previous manual process. Recommendation relevance can be evaluated through expert review and campaign outcomes such as click-through rate, booking conversion, and cost per acquisition.
>>>>>>> 8c28a0f (docs: update report)

= Conclusion
== Project Summary
This project addresses the need for structured, data-supported tourism campaign decisions in Đà Lạt. It proposes a four-layer DW-DSS, a dimensional analytical model, and an interactive Qt/QML application.

== Achievements
<<<<<<< HEAD
 - Defined the OTA marketing problem and stakeholder requirements.
 - Designed a classical two-level architecture.
 - Designed a logical star schema.
 - Developed the seasonal, momentary, sentiment, weather, and composite scoring approach.
 - Implemented an interactive QML dashboard prototype.
 - Implemented top recommendations, trend exploration, signal comparison, simulations, theme and event management, weight settings, and campaign briefs.
 - Implemented the Scala 3 REST backend, PostgreSQL/TiDB warehouse schema, HikariCP database pool, Kaggle raw ingestion, Open-Meteo synchronization, and database-backed what-if operations.
=======
- Defined the OTA marketing problem and stakeholder requirements.
- Designed a classical two-level architecture.
- Designed a logical star schema.
- Developed the seasonal, momentary, sentiment, weather, and composite scoring approach.
- Implemented an interactive QML dashboard.
- Implemented top recommendations, trend exploration, signal comparison, simulations, theme and event management, weight settings, and campaign briefs.
- Implemented the Scala 3 REST backend, PostgreSQL/TiDB warehouse schema, HikariCP database pool, Kaggle raw ingestion, Open-Meteo synchronization, and database-backed what-if operations.
>>>>>>> 8c28a0f (docs: update report)

== Contributions
Business contribution: Provides a repeatable method for theme and segment decisions.

Technical contribution: Demonstrates separation of sources, processing, storage, and decision support.

Practical contribution: Offers a user-facing interface for comparing campaign scenarios.

== Limitations and Future Development
The project completes the core frontend, backend, warehouse, ingestion, and recommendation functions. Opportunities for further development include validating the momentary-trend formulation against longer and more diverse historical datasets, integrating a verified sentiment source or method, and calibrating weather sensitivity rules with observed tourist behavior and campaign outcomes.

Scenario adjustments in the frontend and backend can be unified and covered by broader sensitivity and consistency tests. The themes, events, customer segments, time series, and weights can be expanded for greater destination and population coverage, and real advertising conversion data can be incorporated to evaluate recommendation relevance and business impact.

Future work can also broaden live-source integration and tourism-specific transformations, expand Spark processing and warehouse automation, complete frontend/backend unification, and assess weight choices and ranking stability through sensitivity analysis and explainability measures. Wider historical coverage, formal usability testing, authentication and user management, web or cloud deployment, scheduled refreshes, audit logging, and stronger rollback or data-quality controls are additional improvement opportunities.

== Final Remarks
Data warehousing and decision support can improve the speed and transparency of tourism marketing decisions. The current implementation demonstrates the core frontend, backend, warehouse, ingestion, and recommendation workflow; further work can deepen data coverage, validation, integration, and production readiness.

#heading(level: 1, numbering: none)[References]
+ [1] R. Kimball and M. Ross, /The Data Warehouse Toolkit: The Definitive Guide to Dimensional Modeling/. 3rd ed. Wiley, 2013.
+ [2] W. H. Inmon, /Building the Data Warehouse/. 4th ed. Wiley, 2005.
+ [3] E. Turban, R. Sharda, and D. Delen, /Decision Support and Business Intelligence Systems/. 10th ed. Pearson, 2014.
+ [4] Apache Software Foundation, “Apache Spark documentation,” https://spark.apache.org/docs/latest/.
+ [5] Scala Contributors, “Scala 3 documentation,” https://docs.scala-lang.org/.
+ [6] The PostgreSQL Global Development Group, “PostgreSQL documentation,” https://www.postgresql.org/docs/.
+ [7] Google, “Google Trends Help,” https://support.google.com/trends/.
+ [8] Open-Meteo, “Weather API documentation,” https://open-meteo.com/en/docs.
+ [9] The Qt Project, “Qt documentation,” https://doc.qt.io/.
+ [10] The Qt Project, “QML applications,” https://doc.qt.io/qt-6/qmlapplications.html.

<<<<<<< HEAD
#set heading(numbering: (..nums) => "Appendix " + nums.pos().map(str).join(".") + ".")
#counter(heading).update(0)
#include credit
#include schema
#include system
#include eqn
=======
#heading(level: 1, numbering: none)[Appendix 1. Teamwork Report]
#heading(level: 2, numbering: none)[1.1 Team Member Information]
#table(
  columns: (10mm, 42mm, 28mm, 78mm),
  inset: 5pt,
  table.header[*No.*][*Full Name*][*Student ID*][*Assigned Work*],
  [1], [Lê Nguyễn Gia Bảo], [2210216], [Backend implementation module],
  [2], [Phan Quang Minh], [2252486], [Frontend implementation module],
  [3], [Trương Xuân Sang], [2353045], [Presentation file preparation],
  [4], [Nguyễn Tấn Hưng], [2352439], [Video preparation],
  [5], [Đỗ Thái Phong], [2352903], [Report preparation],
)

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

The intended source-to-front-end data flow is: source systems → ETL staging → PostgreSQL/TiDB warehouse → REST backend → QML application. The current repository implements the warehouse and REST portions, while the QML application still consumes its own in-memory store. Component interaction proceeds from that store to trend, matrix, recommendation, simulation, and campaign brief components.

#heading(level: 1, numbering: none)[Appendix 4. Analytical Model and Mathematical Formulas]
The analytical model accepts four normalized component values per theme and cursor position:

$ S_"final"(t) = op("clamp")_(0,1)(w_s S(t) + w_m M(t) + w_n N(t) + w_w W(t)) $

where $S$ is seasonal interest, $M$ is momentary interest, $N$ is sentiment, and $W$ is weather suitability. The weights are normalized by their total before scoring. In the current QML helper, a total at or below 0.0001 falls back to four equal weights; invalid or negative values should still be rejected at the input boundary in a production version.

The intended momentary feature is:

$ M(t) = norm(R_(7d)(t) / A_"seasonal"(t)) $

The current UI does not derive this ratio from live observations; it reads a predefined normalized series. Thus, the formula describes the intended analytical feature, not a measured model result.

For rain, the implementation applies:

$ W'_"outdoor" = op("clamp")_(0,1)(W - 0.55 r) $

$ W'_"indoor" = op("clamp")_(0,1)(W + 0.14) $

where $r$ is the theme's configured rain sensitivity. Event boosts modify momentary interest, holiday simulation adds 0.14 to seasonal interest, viral simulation multiplies momentary interest by 1.22, and cold simulation applies theme-specific changes. Modified values are capped to $[0,1]$. Themes are ranked in descending composite score; the backup is the first ranked indoor theme, or the last-ranked theme if all candidates are outdoor.
>>>>>>> 8c28a0f (docs: update report)

#heading(level: 1, numbering: none)[Appendix 5. Application Screenshots]
The repository does not contain screenshots of the running QML application. To avoid presenting mockups as captured evidence, no UI image is included here. For a final submission, capture the dashboard, trend explorer, signal matrix, ranked recommendations, simulation dock, theme and event management, settings, and campaign brief from the same application run, and include the selected segment, window, and active scenario in each caption.

#heading(level: 1, numbering: none)[Appendix 6. Testing Documentation]
The current MUnit suite contains one weather-code classification test and does not test the REST API, database, ingestion, or DSS behavior. A focused future test set should include:

 + Weight normalization: balanced, viral, and safe presets each sum to 1; a total at or below 0.0001 produces four equal fallback weights.
 + Score calculation: known component inputs produce the expected weighted score and clamp at the boundaries.
 + Scenario isolation: rain, cold, holiday, and viral changes affect the intended signals without mutating baseline arrays.
 + Freshness classification: deltas at, above, and below the ±0.025 thresholds map to rising, peak, or cooling.
 + Filtering and ordering: inactive themes are excluded, segment filters are applied, and results sort descending by score.
 + Backup selection: the first eligible indoor theme is chosen, with the documented fallback when none exists.

UI tests should additionally verify range controls, language changes, add/edit/enable actions, brief generation, copy feedback, and reset behavior. These are recommended cases, not tests already run.

#heading(level: 1, numbering: none)[Appendix 7. ETL Implementation Details]
The repository implements Kaggle raw-data ingestion and Open-Meteo synchronization as part of the core pipeline. An operational ETL run preserves source provenance and batch identifiers, validates schema and date coverage, handles invalid rows according to documented rules, deduplicates at the declared grain, and loads dimensions before facts. Credentials are supplied through environment or secret configuration rather than source files. Repeated runs use identifiable batch state and idempotent load behavior.

#heading(level: 1, numbering: none)[Appendix 8. SQL Scripts]
The repository contains PostgreSQL/TiDB-compatible DDL in `sql/01_init_dw.sql`, including `dw.fact_theme_signal`, dimensions, model weights, events, feedback, and `raw.ingest_audit`. The following schema fragment represents the report's analytical fact grain and corresponds to the implemented table structure.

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
  table.header[*Source*][*Intended use*][*Current status*][*Data considerations*],
  [Google Trends], [Search interest by theme keyword and time], [Theme and trend structures are implemented; live-source coverage can be expanded], [Relative index, keyword ambiguity, geographic and temporal coverage],
  [Open-Meteo], [Temperature and precipitation by date], [Core archive synchronization and weather processing are implemented], [Location, units, forecast/historical distinction, missing periods],
  [Kaggle], [Supplementary tourism or review data], [Generic CSV raw ingestion and warehouse support are implemented], [License, provenance, coverage, freshness, schema, and sampling bias],
)

Detailed record counts, collection periods, and measured completeness should be reported from the selected final datasets when those datasets are attached to the submitted implementation.

#heading(level: 1, numbering: none)[Appendix 10. Additional Materials]
 - Project architecture: `docs/arch_4layer_2level_dalat_dss.drawio`
 - Logical star schema: `docs/star_schema_dalat_dss.drawio`
 - Presentation outline: `docs/presentation.mdx`
 - QML application: `ui/`
 - Scala backend: `build.sbt`, `src/main/scala/dalatdss/Main.scala`, and `src/main/scala/dalatdss/services/`
 - Database scripts: `sql/01_init_dw.sql` and `sql/02_seed_reference.sql`
 - Backend guide and container setup: `docs/backend-guide.mdx`, `Dockerfile`, and `docker-compose.yml`
