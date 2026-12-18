# Image of the registration service (change add-registration-and-trial, design D1). Build context: portal/
# Maven comes with the image instead of through mvnw: Maven Central answers shared CI runners with 429 at times.
# Keep the version in line with .mvn/wrapper/maven-wrapper.properties.
FROM maven:3.10.0-eclipse-temurin-25-alpine AS build
WORKDIR /src
COPY pom.xml ./
# Retried for the same reason; finished downloads are kept between attempts.
RUN for wait in 15 45 90 0; do \
		mvn -B -ntp dependency:go-offline && exit 0; \
		[ "$wait" = 0 ] || { echo "Maven failed, next attempt in ${wait}s" >&2; sleep "$wait"; }; \
	done; exit 1
COPY src src
RUN mvn -B -ntp package -DskipTests && cp target/*.jar /app.jar

FROM eclipse-temurin:25-jre-alpine
RUN addgroup -S portal && adduser -S -G portal portal
COPY --from=build /app.jar /app/app.jar
USER portal
ENV TZ=Europe/Zurich
EXPOSE 8082
HEALTHCHECK --interval=10s --timeout=3s --start-period=60s --retries=5 \
	CMD wget -q -O /dev/null http://127.0.0.1:8082/health || exit 1
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=60", "-XX:+UseCompactObjectHeaders", "-jar", "/app/app.jar"]
