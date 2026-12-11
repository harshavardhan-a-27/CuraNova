package com.hospital.listener;

import com.hospital.DBConnection;
import com.hospital.dao.SchemaInitializer;
import javax.servlet.ServletContext;
import javax.servlet.ServletContextEvent;
import javax.servlet.ServletContextListener;

/**
 * Initializes connection pool and idempotent DB schema upgrades at webapp startup.
 */
public class AppContextListener implements ServletContextListener {

    @Override
    public void contextInitialized(ServletContextEvent sce) {
        ServletContext ctx = sce.getServletContext();
        DBConnection.init(ctx);
        SchemaInitializer.initialize(ctx);
    }

    @Override
    public void contextDestroyed(ServletContextEvent sce) {
        DBConnection.shutdown();
    }
}
