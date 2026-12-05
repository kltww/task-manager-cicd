FROM eclipse-temurin:21-jre

WORKDIR /app

# JAR передаётся в контекст сборки после шага download-artifact.
COPY target/task-manager-cicd-1.0.0.jar app.jar

EXPOSE 8080

ENTRYPOINT ["java", "-jar", "/app/app.jar"]
