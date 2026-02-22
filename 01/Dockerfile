FROM amazoncorretto:11-al2-jdk
ENV DBHOST=""
ENV DBPORT=""
RUN mkdir /app
COPY target/knote-java-1.0.0.jar /app
CMD [ "java", "-jar", "/app/knote-java-1.0.0.jar" ]
