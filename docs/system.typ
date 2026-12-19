= Appendix 3. System Architecture Diagrams

#figure(
  image("images/arch_4layer_2level_dalat_dss-Classical Two-Level ETL DW Architecture.png", width: 100%),
  caption: [Four-layer architecture and source-to-front-end data flow.]
)

The intended source-to-front-end data flow is: source systems → ETL staging → PostgreSQL/TiDB warehouse → REST backend → QML application. The current repository implements the warehouse and REST portions, while the QML application still consumes its own in-memory store. Component interaction proceeds from that store to trend, matrix, recommendation, simulation, and campaign brief components.

