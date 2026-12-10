FROM sbtscala/scala-sbt:eclipse-temurin-25.0.4_7_1.x

WORKDIR /app

COPY project ./project
COPY build.sbt ./build.sbt
RUN sbt update || sbt update || sbt update

COPY sql ./sql
COPY src ./src
RUN sbt compile

EXPOSE 8000
CMD ["sbt", "run"]
