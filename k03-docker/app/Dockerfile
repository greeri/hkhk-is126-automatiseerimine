ARG HUB=docker.io/library

# Esimene aste: Maven ehitab WAR-faili
FROM ${HUB}/maven:3-eclipse-temurin-21 AS build
WORKDIR /src
COPY pom.xml .
RUN mvn -B -q dependency:go-offline     # sõltuvused alla, enne koodi
COPY src ./src
RUN mvn -B -q package -DskipTests      # valmib target/labori-seis.war

# Teine aste: Tomcat käivitab WAR-i
FROM ${HUB}/tomcat:10.1-jre21-temurin
COPY --from=build /src/target/labori-seis.war /usr/local/tomcat/webapps/ROOT.war
EXPOSE 8080
HEALTHCHECK --interval=10s --timeout=3s --start-period=60s --retries=3 \
  CMD curl -fsS http://localhost:8080/health || exit 1
ARG GIT_SHA=unknown
ENV GIT_SHA=${GIT_SHA}
LABEL org.opencontainers.image.revision="${GIT_SHA}"
CMD ["catalina.sh", "run"]