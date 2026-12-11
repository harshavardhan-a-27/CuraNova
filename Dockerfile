
FROM tomcat:9.0-jdk17-temurin

# Configure memory for Render's free instance
ENV CATALINA_OPTS="-Xms64m -Xmx320m -XX:MaxMetaspaceSize=128m"

# Download MySQL JDBC driver
RUN apt-get update && \
    apt-get install -y --no-install-recommends curl && \
    curl -fL \
    https://repo.maven.apache.org/maven2/com/mysql/mysql-connector-j/8.4.0/mysql-connector-j-8.4.0.jar \
    -o /usr/local/tomcat/lib/mysql-connector-j.jar && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

# Remove default Tomcat applications
RUN rm -rf /usr/local/tomcat/webapps/*

# Copy CuraNova application into Tomcat ROOT
COPY . /usr/local/tomcat/webapps/ROOT/

# Render application port
EXPOSE 10000

# Start Tomcat using Render's assigned port
CMD ["sh", "-c", "sed -i \"s/port=\\\"8080\\\"/port=\\\"${PORT:-10000}\\\"/\" \"$CATALINA_HOME/conf/server.xml\" && catalina.sh run"]
