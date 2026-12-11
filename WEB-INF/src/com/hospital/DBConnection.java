package com.hospital;

import java.io.InputStream;
import java.sql.Connection;
import java.sql.SQLException;
import java.util.Properties;
import javax.naming.InitialContext;
import javax.servlet.ServletContext;
import org.apache.tomcat.jdbc.pool.DataSource;
import org.apache.tomcat.jdbc.pool.PoolProperties;

/**
 * Centralized database connection provider backed by Tomcat JDBC Connection Pool.
 * Configuration precedence: JNDI ("java:comp/env/jdbc/hospitaldb"), environment
 * variables (CURANOVA_DB_*), then WEB-INF/db.properties.
 */
public final class DBConnection {

    private static volatile javax.sql.DataSource jndiDataSource;
    private static volatile DataSource poolDataSource;
    private static volatile Properties fileProps = new Properties();

    private DBConnection() {
    }

    public static synchronized void init(ServletContext ctx) {
        if (ctx != null) {
            try (InputStream is = ctx.getResourceAsStream("/WEB-INF/db.properties")) {
                if (is != null) {
                    Properties p = new Properties();
                    p.load(is);
                    fileProps = p;
                }
            } catch (Exception e) {
                ctx.log("Unable to read /WEB-INF/db.properties", e);
            }
        }
        try {
            InitialContext ic = new InitialContext();
            Object ds = ic.lookup("java:comp/env/jdbc/hospitaldb");
            if (ds instanceof javax.sql.DataSource) {
                jndiDataSource = (javax.sql.DataSource) ds;
                return;
            }
        } catch (Exception ignored) {
            // JNDI resource not configured; fall back to Tomcat JDBC pool.
        }
        ensurePool();
    }

    private static synchronized DataSource ensurePool() {
        if (poolDataSource != null) {
            return poolDataSource;
        }
        String url = envOrProp("CURANOVA_DB_URL", "db.url",
            "jdbc:mysql://localhost:3306/hospitaldb?useSSL=false&allowPublicKeyRetrieval=true&characterEncoding=UTF-8");
        String user = envOrProp("CURANOVA_DB_USER", "db.username", "root");
        String pass = envOrProp("CURANOVA_DB_PASS", "db.password", "");

        PoolProperties p = new PoolProperties();
        p.setUrl(url);
        p.setDriverClassName("com.mysql.cj.jdbc.Driver");
        p.setUsername(user);
        p.setPassword(pass);
        p.setInitialSize(parseInt(fileProps.getProperty("db.pool.initialSize"), 3));
        p.setMaxActive(parseInt(fileProps.getProperty("db.pool.maxActive"), 25));
        p.setMaxIdle(parseInt(fileProps.getProperty("db.pool.maxIdle"), 10));
        p.setMinIdle(parseInt(fileProps.getProperty("db.pool.minIdle"), 2));
        p.setMaxWait(10000);
        p.setTestOnBorrow(true);
        p.setValidationQuery("SELECT 1");
        p.setValidationInterval(30000);
        p.setRemoveAbandoned(true);
        p.setRemoveAbandonedTimeout(60);

        DataSource ds = new DataSource();
        ds.setPoolProperties(p);
        poolDataSource = ds;
        return poolDataSource;
    }

    public static Connection getConnection() throws SQLException {
        if (jndiDataSource != null) {
            return jndiDataSource.getConnection();
        }
        return ensurePool().getConnection();
    }

    public static synchronized void shutdown() {
        if (poolDataSource != null) {
            poolDataSource.close(true);
            poolDataSource = null;
        }
    }

    private static String envOrProp(String envKey, String propKey, String fallback) {
        String env = System.getenv(envKey);
        if (env != null && !env.trim().isEmpty()) {
            return env.trim();
        }
        String prop = fileProps.getProperty(propKey);
        return prop != null ? prop.trim() : fallback;
    }

    private static int parseInt(String val, int fallback) {
        if (val == null) return fallback;
        try {
            return Integer.parseInt(val.trim());
        } catch (NumberFormatException e) {
            return fallback;
        }
    }
}
