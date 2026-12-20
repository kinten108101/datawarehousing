# Final Report Outline
## Đà Lạt Data Warehouse & Decision Support System

## 1. Introduction

### 1.1 Background
- Introduce the tourism industry in Đà Lạt and its importance to travel agencies and online travel agencies (OTAs).
- Explain how tourism demand is influenced by seasonal patterns, holidays, festivals, weather conditions, and online trends.
- Introduce the role of data analytics and data-driven decision-making in tourism marketing.
- Explain why a centralized data warehouse can help consolidate information from multiple sources.

### 1.2 Motivation
- Explain the limitations of traditional marketing decisions based mainly on experience or historical information.
- Discuss the difficulty of identifying changes in tourist interests and short-term trends.
- Highlight the need to combine long-term seasonal patterns with recent signals.
- Explain the motivation for developing a Data Warehouse-based Decision Support System (DW-DSS).

### 1.3 Project Objectives
The main objectives of this project are:
- Consolidate tourism-related data from multiple sources.
- Analyze seasonal and momentary tourism trends in Đà Lạt.
- Identify promising advertising themes and potential customer segments.
- Consider sentiment and weather conditions when evaluating tourism opportunities.
- Develop an interactive decision support interface for marketing recommendations.
- Provide what-if simulations to help users evaluate different marketing scenarios.

### 1.4 Project Scope
- **Geographical scope:** Đà Lạt, Viet Nam.
- **Business scope:** Tourism marketing and advertising decisions for an Online Travel Agency.
- **Data scope:** Search trends, weather information, and tourism-related datasets.
- **Analytical scope:** Seasonal trends, momentary trends, sentiment, weather sensitivity, and composite recommendation scores.
- **Technology scope:** Apache Spark, Scala, PostgreSQL, and Qt/QML.
- **User scope:** Marketing managers, content strategists, partner coordinators, and technical teams.

### 1.5 Report Organization
- Briefly describe the purpose and content of each chapter.
- Explain how the report progresses from business problem identification to solution design, implementation, and evaluation.

---

## 2. Business Problem Definition

### 2.1 Business Context
- Introduce the Online Travel Agency (OTA) business scenario.
- Explain the role of marketing campaigns in attracting tourists to Đà Lạt.
- Describe how marketing teams need to select advertising themes, target customer segments, and determine appropriate campaign timing.
- Explain why decisions should consider both historical tourism patterns and recent changes in tourist interests.

### 2.2 Problem Statement
Define the main business problem:

> How can an Online Travel Agency identify promising tourism advertising themes, select appropriate customer segments, and make timely marketing decisions by combining seasonal tourism patterns, recent search trends, sentiment information, and weather conditions?

The system should help marketing teams:
- Identify tourism themes with strong potential.
- Distinguish long-term seasonal demand from short-term trends.
- Detect increasing or decreasing tourist interest.
- Evaluate the influence of weather and external events.
- Recommend approximately one to three priority advertising themes, together with alternative recommendations.

### 2.3 Stakeholders
Identify the main stakeholders and their responsibilities:

- **Marketing Manager:** Makes campaign decisions and allocates marketing resources.
- **Content Strategist:** Develops advertising content based on recommended tourism themes.
- **Partner Coordinator:** Coordinates with hotels, restaurants, attractions, and other tourism partners.
- **Data/Technical Team:** Maintains data sources, the data warehouse, analytical models, and the application.

### 2.4 Business Questions
Define the questions that the proposed system should answer.

- **BQ1 – Tourism Opportunity:** Which tourism themes currently have the greatest advertising potential?
- **BQ2 – Trend Freshness:** Is a theme experiencing a long-term seasonal increase or a short-term viral trend?
- **BQ3 – Customer Segmentation:** Which customer segments are most relevant to each tourism theme?
- **BQ4 – External Conditions:** How might weather conditions, holidays, or special events influence the attractiveness of a theme?
- **BQ5 – Alternative Recommendations:** If the highest-ranked theme becomes unsuitable, what alternative should the marketing team consider?

### 2.5 Business Key Performance Indicators (KPIs)
Define the business indicators used to evaluate the effectiveness of the proposed solution.

- **Marketing Effectiveness:** Ability to identify relevant advertising themes and customer segments.
- **Resource Allocation Effectiveness:** Ability to prioritize marketing opportunities and avoid unsuitable campaigns.
- **Decision-Making Efficiency:** Reduction in the time required to collect information and prepare campaign decisions.
- **Recommendation Relevance:** Degree to which the recommended themes match current tourism conditions.

### 2.6 Functional Requirements
The system should provide the following functions:

1. Select a campaign time window.
2. Display tourism trends over time.
3. Compare different tourism themes.
4. Filter information by customer segment.
5. Display seasonal, momentary, sentiment, and weather-related indicators.
6. Calculate and rank advertising opportunities.
7. Simulate different external conditions through what-if scenarios.
8. Provide alternative recommendations.
9. Generate a campaign brief summarizing the recommended themes.
10. Allow users to provide feedback on recommendations.

### 2.7 Non-Functional Requirements
- **Data Consistency:** Data from different sources should follow consistent formats and definitions.
- **Maintainability:** The system should support future updates to data sources, themes, and analytical models.
- **Usability:** The interface should be understandable to non-technical marketing users.
- **Performance:** Dashboard operations and analytical queries should execute within reasonable time.
- **Scalability:** The architecture should allow additional datasets and analytical functions.
- **Reliability:** The system should handle missing or inconsistent data appropriately.

### 2.8 Business Workflow
Describe the expected workflow of a marketing user:

1. Select the intended campaign period.
2. Review tourism trends and recommended themes.
3. Examine detailed indicators and customer segments.
4. Apply what-if scenarios to evaluate possible changes in conditions.
5. Review the final recommendations and generate a campaign brief.

---

## 3. Proposed Solution

### 3.1 Solution Overview
- Introduce the proposed Data Warehouse-based Decision Support System (DW-DSS).
- Explain how the system consolidates tourism-related information into a centralized analytical environment.
- Describe how the data warehouse supports trend analysis and how the decision support interface presents actionable recommendations.
- Explain how the solution addresses the business questions defined in Chapter 2.

### 3.2 System Architecture

#### 3.2.1 Overall Architecture
- Present the proposed four-layer, two-level architecture.
- Explain the responsibilities of each layer.
- Include the architecture diagram from `docs/arch_4layer_2level_dalat_dss.drawio`.

#### 3.2.2 Data Source Layer
Describe the external data sources:

- **Google Trends:** Provides search interest information related to tourism themes.
- **Open-Meteo:** Provides weather information, including temperature and precipitation.
- **Kaggle:** Provides supplementary tourism-related datasets, depending on the selected dataset.

#### 3.2.3 Data Processing Layer
- Explain the role of Apache Spark and Scala.
- Describe the extraction, transformation, and loading (ETL) process.
- Explain how raw data is cleaned, normalized, and prepared for analytical use.

#### 3.2.4 Data Warehouse Layer
- Introduce PostgreSQL as the proposed data warehouse storage system.
- Explain how the Star Schema organizes tourism-related information.
- Describe the fact table and dimension tables.

#### 3.2.5 Decision Support Layer
- Introduce the Qt/QML-based application.
- Explain how the dashboard retrieves and presents analytical information.
- Describe the recommendation, simulation, and campaign brief functions.

### 3.3 Data Source Design

#### 3.3.1 Google Trends Data
- Explain the purpose of collecting search interest data.
- Describe how search keywords are associated with tourism themes.
- Explain how search interest can indicate changes in tourist attention.

#### 3.3.2 Weather Data
- Explain the importance of weather conditions in tourism decisions.
- Describe the relevant weather attributes, such as temperature and precipitation.
- Explain how weather information can influence outdoor and indoor tourism recommendations.

#### 3.3.3 Supplementary Tourism Data
- Introduce the selected Kaggle dataset or other supplementary data.
- Describe the information available in the selected dataset.
- Explain how the data contributes to tourism analysis.
- Clearly identify any limitations in coverage, freshness, or completeness.

### 3.4 Data Warehouse Design

#### 3.4.1 Dimensional Modeling
- Explain the use of dimensional modeling and the Star Schema.
- Describe why this model is appropriate for analytical queries.
- Include the Star Schema diagram from `docs/star_schema_dalat_dss.drawio`.

#### 3.4.2 Fact Table
Introduce the proposed `fact_signal` table.

- **Grain:** One record represents a combination of date, tourism theme, customer segment, and weather condition.
- **Measures:** Search interest, mention counts, and calculated analytical scores, depending on available source data.
- **Foreign Keys:** References to the corresponding dimension tables.

#### 3.4.3 Dimension Tables
Describe the main dimension tables:

- **dim_date:** Stores date-related attributes, including day, month, quarter, year, and seasonal information.
- **dim_theme:** Stores tourism theme information, keywords, and theme classifications.
- **dim_segment:** Stores customer segment information.
- **dim_weather:** Stores weather-related attributes and classifications.

#### 3.4.4 Database Design Considerations
- Define primary keys and foreign key relationships.
- Explain data types and constraints.
- Discuss indexing strategies for commonly queried attributes.
- Explain how the schema supports analytical queries.

### 3.5 Analytical and Recommendation Model

#### 3.5.1 Seasonal Trend Analysis
- Explain how historical data is used to identify recurring tourism patterns.
- Describe how monthly, quarterly, or yearly patterns can reveal seasonal demand.
- Explain how seasonal information supports long-term campaign planning.

#### 3.5.2 Momentary Trend Analysis
- Explain how recent search interest is compared with historical seasonal averages.
- Introduce the momentary trend concept:

  `Momentary Trend = norm(Recent7d / SeasonalAvg)`

- Explain how this indicator helps identify short-term increases or decreases in tourist interest.
- Describe the normalization method used in the implementation.

#### 3.5.3 Sentiment Analysis
- Explain the role of sentiment information in evaluating tourism themes.
- Describe how positive or negative sentiment can influence advertising attractiveness.
- Specify the source and method used to obtain sentiment information, if implemented.

#### 3.5.4 Weather Sensitivity Analysis
- Explain how weather conditions influence different tourism themes.
- Describe the relationship between weather conditions and outdoor or indoor activities.
- Explain how weather-related indicators contribute to recommendation decisions.

#### 3.5.5 Composite Recommendation Score
- Introduce the weighted scoring model used to rank tourism themes.
- Explain the normalization of individual indicators.
- Present the general weighted-sum formula:

  `Score = w1 × Seasonal + w2 × Momentary + w3 × Sentiment + w4 × Weather`

- Explain the meaning of each weight.
- State that the weights should sum to 1.
- Describe how the system ranks themes and selects the highest-priority recommendations.

#### 3.5.6 Recommendation Strategy
- Explain how the system selects the top one to three tourism themes.
- Describe how alternative themes are identified.
- Explain how recommendations are presented to marketing users.

### 3.6 What-If Simulation Design
Introduce the simulation functions that allow users to evaluate alternative scenarios.

- **Rain Scenario:** Simulates rainy conditions and their potential influence on tourism themes.
- **Cold Weather Scenario:** Simulates colder conditions and evaluates their influence on recommendations.
- **Holiday Scenario:** Simulates increased tourism interest associated with holidays.
- **Viral Trend Scenario:** Simulates a sudden increase in interest for a particular tourism theme.

Explain how the system recalculates or adjusts recommendations under these scenarios.

### 3.7 Technology Selection
Describe the technologies used or proposed for the project.

- **Scala:** Main programming language for data processing.
- **Apache Spark:** Distributed data processing framework.
- **PostgreSQL:** Relational database and proposed data warehouse storage.
- **Qt/QML:** User interface development framework.
- **Google Trends:** Search interest data source.
- **Open-Meteo:** Weather data source.
- **Kaggle:** Supplementary dataset source.

Explain the reason for selecting each technology and its role in the overall architecture.

---

## 4. Application Development

### 4.1 Development Environment and Project Structure

#### 4.1.1 Development Environment
Describe:
- Programming languages and frameworks.
- Development tools and IDEs.
- Database environment.
- Build and dependency management.
- Relevant library versions.

#### 4.1.2 Project Structure
Introduce the main repository directories and their responsibilities:

- `src/main/scala/`: Main Scala application source code.
- `src/test/scala/`: Test source code.
- `pipe/`: Data processing or pipeline-related components, if implemented.
- `ui/`: Main QML interface.
- `ui/components/`: Reusable UI components.
- `ui/views/`: Application views and screens.
- `docs/`: Architecture diagrams, database diagrams, and presentation documentation.
- `build.sbt`: Scala build configuration and dependencies.

### 4.2 Data Extraction

#### 4.2.1 Google Trends Extraction
- Explain how search trend data is collected.
- Describe the selected keywords and tourism themes.
- Explain the time range and geographic scope of the collected information.
- Discuss any limitations in data availability.

#### 4.2.2 Weather Data Extraction
- Explain how weather information is retrieved from Open-Meteo.
- Describe the selected weather attributes.
- Explain how weather data is associated with relevant dates and tourism themes.

#### 4.2.3 Supplementary Dataset Extraction
- Introduce the selected supplementary dataset.
- Describe its structure and relevant attributes.
- Explain how it is imported into the processing environment.

### 4.3 ETL Pipeline Implementation

#### 4.3.1 Extraction
- Describe how data is obtained from external sources.
- Explain the input formats and extraction procedures.

#### 4.3.2 Transformation
Describe the data transformation procedures:

- Data cleaning.
- Handling missing values.
- Removing duplicate records.
- Standardizing date and time formats.
- Normalizing numerical values.
- Mapping keywords to tourism themes.
- Combining information from different sources.

#### 4.3.3 Loading
- Explain how transformed data is loaded into the data warehouse.
- Describe the loading order of dimension and fact tables.
- Explain how primary keys and foreign keys are maintained.

#### 4.3.4 Pipeline Execution
- Describe how the ETL pipeline is executed.
- Explain the processing sequence.
- Include relevant code snippets and execution results.

### 4.4 Data Warehouse Implementation

#### 4.4.1 Database Creation
- Explain how the PostgreSQL database is configured.
- Describe the creation of the required tables.

#### 4.4.2 Table Implementation
- Present the implementation of `fact_signal`.
- Present the implementation of `dim_date`, `dim_theme`, `dim_segment`, and `dim_weather`.
- Explain primary keys, foreign keys, and constraints.

#### 4.4.3 Data Loading and Verification
- Explain how records are inserted or updated.
- Describe how data integrity is checked.
- Include example records or query results.

#### 4.4.4 Analytical Queries
Provide examples of queries used to:
- Retrieve tourism trends over a selected period.
- Compare tourism themes.
- Analyze customer segments.
- Calculate recommendation scores.
- Retrieve the highest-ranked themes.

### 4.5 Decision Support Application Development

#### 4.5.1 Main Dashboard
- Introduce the main application interface.
- Explain the overall dashboard layout.
- Describe how users navigate between the main functions.

#### 4.5.2 Trend Explorer
Discuss the `TrendExplorerCard` component.

- Display tourism trends over time.
- Compare historical and recent interest.
- Help users identify changes in tourism demand.

#### 4.5.3 Signal Matrix
Discuss the `SignalMatrixPanel` component.

- Display analytical indicators for different tourism themes.
- Allow users to compare seasonal, momentary, sentiment, and weather signals.
- Help users understand the factors influencing recommendations.

#### 4.5.4 Recommendation Display
Discuss the `TopRecommendationStrip` component.

- Present the highest-ranked tourism themes.
- Display relevant recommendation information.
- Provide alternative recommendations where applicable.

#### 4.5.5 Simulation Interface
Discuss the `SimulationBar` component.

- Provide rain, cold weather, holiday, and viral trend scenarios.
- Support balanced, viral, and safe presets.
- Allow users to compare recommendations under different conditions.
- Provide backup recommendations and reset functionality.

#### 4.5.6 Tourism Theme Management
Discuss the `DanhMucCoSoView.qml` view.

- Add and manage tourism themes.
- Configure related keywords.
- Associate themes with customer segments.
- Configure outdoor or rain sensitivity.
- Enable or disable individual themes.

#### 4.5.7 Event Management
Discuss the `DanhMucSuKienView.qml` view.

- Add and manage tourism events.
- Configure event date ranges.
- Associate events with tourism themes.
- Configure event-related recommendation boosts.
- Enable or disable events.

#### 4.5.8 Settings and Weight Configuration
Discuss the `SettingsView.qml` view.

- Configure the weights of analytical indicators.
- Explain the normalization settings.
- Describe reset functionality.
- Introduce language selection.

#### 4.5.9 Campaign Brief Generation
Discuss the `CampaignBriefModal` component.

- Summarize the top three recommended themes.
- Display backup recommendations.
- Provide role-oriented campaign summaries.
- Support copying the generated campaign brief.
- Allow users to provide feedback.

### 4.6 System Integration
- Explain how the data processing layer, data warehouse, analytical model, and user interface are intended to work together.
- Describe the data flow from external sources to the final dashboard.
- Explain how analytical results are retrieved and displayed.
- Identify any components that are currently simulated or use predefined data instead of live database results.

### 4.7 Application Execution and Demonstration
Present a practical demonstration following the business workflow:

1. Launch the application.
2. Select a campaign period.
3. Review tourism trends and recommendations.
4. Inspect detailed analytical indicators.
5. Apply different what-if scenarios.
6. Compare the resulting recommendations.
7. Generate and review a campaign brief.

Include screenshots and explanations of the main application functions.

---

## 5. Evaluation

### 5.1 Evaluation Objectives
Evaluate the system based on:

- Functional correctness.
- Data quality.
- Data warehouse design.
- Analytical model behavior.
- Recommendation relevance.
- User interface usability.
- System performance.
- Business usefulness.

### 5.2 Functional Testing

Design test cases for the main application functions.

| Test Case | Expected Result |
|---|---|
| Select a campaign time window | Dashboard displays information for the selected period |
| Change customer segment | Relevant information and recommendations are updated |
| View tourism trends | Trend information is displayed correctly |
| Change analytical weights | Recommendation scores are recalculated |
| Enable rain scenario | Recommendations reflect the simulated rainy conditions |
| Enable viral trend scenario | Recommendations reflect the simulated increase in interest |
| Generate campaign brief | A campaign summary is displayed |
| Change application language | Interface text changes to the selected language |

Include actual test results and screenshots where available.

### 5.3 ETL and Data Quality Evaluation
Evaluate the quality of the extracted and transformed data.

- **Completeness:** Percentage of required fields containing valid values.
- **Missing Values:** Number and percentage of missing records or attributes.
- **Duplicate Records:** Number of duplicate records detected.
- **Consistency:** Whether data follows standardized formats and definitions.
- **Transformation Accuracy:** Whether the ETL transformations produce expected results.
- **Loading Success:** Whether records are successfully loaded into the warehouse.
- **Referential Integrity:** Whether fact table references correctly match dimension records.

Include actual measurements or test results.

### 5.4 Data Warehouse Evaluation
Evaluate the database design and implementation.

- Verify whether the Star Schema follows the intended dimensional model.
- Verify whether the fact table grain is consistent.
- Check the relationships between fact and dimension tables.
- Test representative analytical queries.
- Evaluate the use of indexes and constraints.
- Discuss whether the schema supports the required business questions.

### 5.5 Analytical Model Evaluation

#### 5.5.1 Seasonal Trend Evaluation
- Verify whether the model identifies expected recurring patterns.
- Compare results across different time periods.

#### 5.5.2 Momentary Trend Evaluation
- Verify whether recent changes in search interest are detected.
- Compare short-term trends with seasonal averages.

#### 5.5.3 Sentiment Evaluation
- Examine whether sentiment indicators are available and correctly incorporated.
- Discuss the limitations of the sentiment data and analysis method.

#### 5.5.4 Weather Sensitivity Evaluation
- Verify whether weather-related changes influence relevant tourism themes.
- Compare recommendations under different weather conditions.

#### 5.5.5 Composite Score Evaluation
- Verify the score calculation.
- Check whether the weights sum to 1.
- Compare rankings under different weight configurations.
- Discuss the stability and interpretability of the recommendations.

### 5.6 What-If Simulation Evaluation

Evaluate the behavior of the system under different scenarios.

| Scenario | Evaluation Focus |
|---|---|
| Normal Conditions | Establish the baseline recommendation ranking |
| Rain Scenario | Examine changes to outdoor and weather-sensitive themes |
| Cold Weather Scenario | Examine changes to weather-sensitive themes |
| Holiday Scenario | Examine the influence of increased event-related interest |
| Viral Trend Scenario | Examine the influence of sudden increases in search interest |

Explain whether the resulting recommendations are consistent with the intended business logic.

### 5.7 Performance Evaluation
Evaluate the performance of the implemented components.

- ETL execution time.
- Data loading time.
- Analytical query execution time.
- Dashboard response time.
- Memory and resource consumption.

Only report measurements that have actually been collected.

### 5.8 Business KPI Evaluation
Discuss how the proposed system supports the business KPIs defined in Chapter 2.

- Ability to identify relevant tourism themes.
- Ability to distinguish seasonal demand from short-term trends.
- Ability to provide alternative recommendations.
- Ability to support more efficient marketing decisions.
- Potential to reduce manual data collection and analysis.

If actual campaign performance data is unavailable, describe these as potential benefits rather than proven business improvements.

### 5.9 Limitations
Discuss the limitations of the current implementation.

Potential limitations include:
- Limited availability or historical coverage of external datasets.
- Incomplete integration of live data sources.
- Predefined or simulated data in parts of the interface.
- Limited validation of the recommendation model.
- Lack of real advertising campaign conversion data.
- Limited testing with actual marketing users.
- Incomplete automation of the ETL process.

Clearly distinguish implemented functions from proposed or simulated functionality.

---

## 6. Conclusion

### 6.1 Project Summary
- Summarize the business problem addressed by the project.
- Recap the proposed DW-DSS architecture.
- Summarize the data warehouse and analytical model.
- Describe the main application functions.

### 6.2 Achievements
Highlight the main achievements of the project, based on the actual implementation:

- Business problem analysis and requirement definition.
- Data warehouse architecture design.
- Star Schema design.
- Tourism trend and recommendation model design.
- Development of the Qt/QML decision support interface.
- Implementation of dashboard, simulation, and campaign brief components.

### 6.3 Contributions
Explain the project's contributions from three perspectives:

- **Business Contribution:** Provides a structured approach to tourism marketing decisions.
- **Technical Contribution:** Demonstrates the design of a data warehouse-based decision support architecture.
- **Practical Contribution:** Provides an interactive interface for exploring tourism trends and evaluating campaign scenarios.

### 6.4 Limitations and Future Development
Discuss possible future improvements:

- Complete the Spark-based ETL pipeline.
- Integrate PostgreSQL with the application.
- Automate periodic data ingestion.
- Expand the historical tourism dataset.
- Improve sentiment analysis.
- Enhance the recommendation algorithm.
- Incorporate actual advertising performance and conversion data.
- Conduct usability testing with real marketing users.
- Add authentication and user management.
- Deploy the system to a web or cloud environment.

### 6.5 Final Remarks
Conclude by explaining the potential of data warehouse and decision support technologies in improving tourism marketing decisions.

---

## References

Use a consistent academic citation format, preferably IEEE.

Organize references into the following categories:

1. **Data Warehouse and Decision Support Systems**
   - Data warehouse concepts.
   - Decision support system architecture.
   - Business intelligence and analytical systems.

2. **Dimensional Modeling**
   - Star Schema.
   - Fact tables and dimension tables.
   - Data warehouse design methodologies.

3. **Data Processing Technologies**
   - Apache Spark documentation.
   - Scala documentation.
   - PostgreSQL documentation.

4. **Data Sources**
   - Google Trends documentation.
   - Open-Meteo API documentation.
   - Documentation and source information for the selected Kaggle dataset.

5. **Application Development**
   - Qt documentation.
   - QML documentation.

6. **Tourism Analytics and Marketing**
   - Academic research on tourism demand forecasting.
   - Research on online search behavior and tourism trends.
   - Research on weather influences on tourism.
   - Research on data-driven tourism marketing.

Ensure that every reference cited in the report appears in the reference list, and every listed reference is used in the report.

---

# Appendices

## Appendix A. Teamwork Report

### A.1 Team Member Information

| No. | Full Name | Student ID | Main Responsibilities | Workload |
|---|---|---|---|---|
| 1 | [Member 1] | [ID] | [Responsibilities] | [Percentage] |
| 2 | [Member 2] | [ID] | [Responsibilities] | [Percentage] |
| 3 | [Member 3] | [ID] | [Responsibilities] | [Percentage] |
| 4 | [Member 4] | [ID] | [Responsibilities] | [Percentage] |

### A.2 Task Distribution
Describe the tasks assigned to each member, including:
- Business analysis and requirement definition.
- Data collection and preprocessing.
- Data warehouse design and implementation.
- Analytical model development.
- Application development.
- Testing and evaluation.
- Report writing and presentation preparation.

### A.3 Collaboration and Coordination
- Explain how team members coordinated their work.
- Describe communication and task management methods.
- Explain how integration and progress tracking were handled.

### A.4 Individual Contributions
Provide a brief explanation of each member's actual contributions.

---

## Appendix B. Detailed Database Schema
- Complete Star Schema diagram.
- Table definitions.
- Column names and data types.
- Primary key and foreign key definitions.
- Example records.

## Appendix C. System Architecture Diagrams
- Four-layer, two-level architecture diagram.
- Data flow diagram.
- Component interaction diagram.
- Application architecture diagram.

## Appendix D. Analytical Model and Mathematical Formulas
- Seasonal trend calculation.
- Momentary trend calculation.
- Sentiment score calculation, if implemented.
- Weather sensitivity calculation.
- Normalization methods.
- Composite recommendation score.
- Weight configuration and ranking logic.

## Appendix E. Application Screenshots
Include screenshots of:
- Main dashboard.
- Trend Explorer.
- Signal Matrix.
- Top Recommendations.
- Simulation interface.
- Tourism Theme Management.
- Event Management.
- Settings.
- Campaign Brief.

Add a short explanation below each screenshot.

## Appendix F. Testing Documentation
- Functional test cases.
- Test inputs and expected outputs.
- Actual test results.
- Error handling tests.
- Performance test results.
- Screenshots of testing procedures.

## Appendix G. ETL Implementation Details
- Data extraction scripts.
- Data transformation logic.
- Data cleaning procedures.
- Data loading scripts.
- Pipeline execution examples.
- Error handling and logging mechanisms.

## Appendix H. SQL Scripts
- Database creation scripts.
- Table creation scripts.
- Primary and foreign key definitions.
- Data insertion scripts.
- Analytical queries.
- Index creation scripts.

## Appendix I. Dataset Description
For each dataset, provide:
- Dataset name.
- Original source.
- Download or access link.
- Collection period.
- Geographic coverage.
- Number of records.
- Available attributes.
- Data format.
- Known limitations.

## Appendix J. Additional Materials
Include other supporting materials that are useful but too detailed for the main report, such as:
- Additional diagrams.
- Extended code snippets.
- Configuration files.
- Additional analytical results.
- User feedback.
- Supplementary tables.