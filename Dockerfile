# CuraNova: JSP/Servlet application on Tomcat 9 (javax.servlet)
FROM tomcat:9.0-jdk17-temurin

ENV CATALINA_OPTS="-Xms64m -Xmx320m -XX:MaxMetaspaceSize=128m"

# Install the MySQL-compatible JDBC driver used by TiDB Cloud.
RUN apt-get update \
    && apt-get install -y --no-install-recommends curl \
    && curl -fL https://repo.maven.apache.org/maven2/com/mysql/mysql-connector-j/8.4.0/mysql-connector-j-8.4.0.jar \
       -o /usr/local/tomcat/lib/mysql-connector-j.jar \
    && apt-get purge -y --auto-remove curl \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /tmp/curanova
COPY . /tmp/curanova/

# Compile the checked-in Java sources against Tomcat 9's Servlet API and JDBC pool.
RUN find WEB-INF/src -name '*.java' -print > /tmp/curanova-sources.txt \
    && test -s /tmp/curanova-sources.txt \
    && mkdir -p WEB-INF/classes \
    && javac --release 8 \
       -cp "$CATALINA_HOME/lib/servlet-api.jar:$CATALINA_HOME/lib/tomcat-jdbc.jar" \
       -d WEB-INF/classes @/tmp/curanova-sources.txt

# Deploy the repository root as Tomcat's ROOT application.
RUN rm -rf "$CATALINA_HOME/webapps/"* \
    && mkdir -p "$CATALINA_HOME/webapps/ROOT" \
    && cp -a /tmp/curanova/. "$CATALINA_HOME/webapps/ROOT/"

EXPOSE 10000

# Render supplies PORT at runtime; Tomcat must listen on that port.
CMD ["sh", "-c", "sed -i \"s/port=\\\"8080\\\"/port=\\\"${PORT:-10000}\\\"/\" \"$CATALINA_HOME/conf/server.xml\" && catalina.sh run"]
