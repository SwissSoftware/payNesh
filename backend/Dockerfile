# Production image of the backend (task 8.1). Build context: backend/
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
RUN addgroup -S pos && adduser -S -G pos pos \
	&& mkdir -p /data/images && chown -R pos:pos /data
COPY --from=build /app.jar /app/app.jar
USER pos
ENV POS_PORT=8081 POS_IMAGE_DIR=/data/images TZ=Europe/Zurich
EXPOSE 8081
HEALTHCHECK --interval=10s --timeout=3s --start-period=60s --retries=5 \
	CMD wget -q -O /dev/null http://127.0.0.1:8081/health || exit 1
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-XX:+UseCompactObjectHeaders", "--enable-native-access=ALL-UNNAMED", "-jar", "/app/app.jar"]
