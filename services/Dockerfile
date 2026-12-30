# One Dockerfile for all five programs. SERVICE says which one.
FROM eclipse-temurin:25-jre
ARG SERVICE
ARG VERSION=0
ENV VERSION=$VERSION
WORKDIR /app
COPY $SERVICE/target/app.jar app.jar

# unpack the jar, and let Java make a memory of its classes: it starts twice as fast
RUN java -Djarmode=tools -jar app.jar extract --destination x \
 && DB_INIT=never java -XX:ArchiveClassesAtExit=x/app.jsa -Dspring.context.exit=onRefresh -jar x/app.jar \
 && rm app.jar

USER 1000
CMD ["java", "-XX:SharedArchiveFile=x/app.jsa", "-XX:MaxRAMPercentage=50", "-XX:+UseSerialGC", "-XX:TieredStopAtLevel=1", "-jar", "x/app.jar"]
