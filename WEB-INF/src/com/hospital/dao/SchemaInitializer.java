package com.hospital.dao;

import com.hospital.DBConnection;
import com.hospital.util.PasswordUtil;
import java.sql.Connection;
import java.sql.DatabaseMetaData;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import javax.servlet.ServletContext;

/**
 * Idempotent schema & seed initializer run once at application startup.
 * Preserves all existing tables and records while adding normalized columns
 * and audit logging needed for production workflows.
 */
public final class SchemaInitializer {

    private SchemaInitializer() {
    }

    public static void initialize(ServletContext ctx) {
        try (Connection con = DBConnection.getConnection()) {
            ensureCoreTables(con);
            ensureAdminsTable(con);
            ensurePatientsColumns(con);
            ensureAppointmentsColumns(con);
            ensureAuditLogTable(con);
        } catch (Exception e) {
            if (ctx != null) {
                ctx.log("SchemaInitializer warning: " + e.getMessage(), e);
            }
        }
    }


    /** Create the application's base tables when deploying to a fresh database. */
    private static void ensureCoreTables(Connection con) throws SQLException {
        try (Statement st = con.createStatement()) {
            st.executeUpdate(
                "CREATE TABLE IF NOT EXISTS patients (" +
                "patient_id INT AUTO_INCREMENT PRIMARY KEY, " +
                "patient_code VARCHAR(40) NOT NULL UNIQUE, " +
                "patient_name VARCHAR(150) NOT NULL, " +
                "dob DATE NULL, " +
                "gender VARCHAR(20) NULL, " +
                "phone VARCHAR(30) NULL, " +
                "address TEXT NULL, " +
                "created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP)"
            );
            st.executeUpdate(
                "CREATE TABLE IF NOT EXISTS doctors (" +
                "doctor_id INT AUTO_INCREMENT PRIMARY KEY, " +
                "doctor_name VARCHAR(150) NOT NULL UNIQUE, " +
                "specialization VARCHAR(120) NULL, " +
                "start_time TIME NULL, " +
                "end_time TIME NULL, " +
                "status VARCHAR(30) NOT NULL DEFAULT 'Available')"
            );
            st.executeUpdate(
                "CREATE TABLE IF NOT EXISTS appointments (" +
                "id INT AUTO_INCREMENT PRIMARY KEY, " +
                "patient_id INT NULL, " +
                "patient_name VARCHAR(150) NOT NULL, " +
                "phone VARCHAR(30) NULL, " +
                "doctor_id INT NULL, " +
                "doctor VARCHAR(150) NOT NULL, " +
                "appointment_date DATE NOT NULL, " +
                "appointment_time TIME NULL, " +
                "reason TEXT NULL, " +
                "status VARCHAR(20) NOT NULL DEFAULT 'Scheduled', " +
                "notes TEXT NULL, " +
                "created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP, " +
                "INDEX idx_appointments_date (appointment_date), " +
                "INDEX idx_appointments_patient (patient_id), " +
                "INDEX idx_appointments_doctor_slot (doctor, appointment_date, appointment_time))"
            );
        }
    }

    private static void ensureAdminsTable(Connection con) throws SQLException {
        try (Statement st = con.createStatement()) {
            st.executeUpdate(
                "CREATE TABLE IF NOT EXISTS admins (" +
                "admin_id INT AUTO_INCREMENT PRIMARY KEY, " +
                "username VARCHAR(50) NOT NULL UNIQUE, " +
                "password_hash VARCHAR(255) NOT NULL, " +
                "full_name VARCHAR(100) NOT NULL DEFAULT 'Administrator', " +
                "role VARCHAR(30) NOT NULL DEFAULT 'ADMIN', " +
                "created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP)"
            );
        }
        // Widen password_hash if created earlier as CHAR(64) so PBKDF2 hashes fit
        try (Statement st = con.createStatement()) {
            st.executeUpdate("ALTER TABLE admins MODIFY COLUMN password_hash VARCHAR(255) NOT NULL");
        } catch (SQLException ignored) {
            // Already compatible
        }
        if (!hasColumn(con, "admins", "role")) {
            try (Statement st = con.createStatement()) {
                st.executeUpdate("ALTER TABLE admins ADD COLUMN role VARCHAR(30) NOT NULL DEFAULT 'ADMIN'");
            }
        }
        try (Statement st = con.createStatement();
             ResultSet rs = st.executeQuery("SELECT COUNT(*) FROM admins")) {
            if (rs.next() && rs.getInt(1) == 0) {
                try (PreparedStatement ps = con.prepareStatement(
                        "INSERT INTO admins (username, password_hash, full_name, role) VALUES (?, ?, ?, ?)")) {
                    ps.setString(1, "admin");
                    ps.setString(2, PasswordUtil.hash("admin123"));
                    ps.setString(3, "System Administrator");
                    ps.setString(4, "ADMIN");
                    ps.executeUpdate();
                }
            }
        }
    }

    private static void ensurePatientsColumns(Connection con) throws SQLException {
        if (!hasColumn(con, "patients", "created_at")) {
            try (Statement st = con.createStatement()) {
                st.executeUpdate(
                    "ALTER TABLE patients ADD COLUMN created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP"
                );
            }
        }
    }

    private static void ensureAppointmentsColumns(Connection con) throws SQLException {
        boolean addedStatus = false;
        if (!hasColumn(con, "appointments", "status")) {
            try (Statement st = con.createStatement()) {
                st.executeUpdate(
                    "ALTER TABLE appointments ADD COLUMN status VARCHAR(20) NOT NULL DEFAULT 'Scheduled'"
                );
                addedStatus = true;
            }
        }
        if (addedStatus) {
            // Backfill existing appointments to match prior date/time-derived status
            try (Statement st = con.createStatement()) {
                st.executeUpdate(
                    "UPDATE appointments SET status = CASE " +
                    "WHEN TIMESTAMP(appointment_date, COALESCE(appointment_time, '00:00:00')) < NOW() " +
                    "THEN 'Completed' ELSE 'Scheduled' END"
                );
            }
        }

        if (!hasColumn(con, "appointments", "doctor_id")) {
            try (Statement st = con.createStatement()) {
                st.executeUpdate("ALTER TABLE appointments ADD COLUMN doctor_id INT NULL");
            }
            try (Statement st = con.createStatement()) {
                st.executeUpdate(
                    "UPDATE appointments a JOIN doctors d ON d.doctor_name = a.doctor " +
                    "SET a.doctor_id = d.doctor_id WHERE a.doctor_id IS NULL"
                );
            } catch (SQLException ignored) {
                // Non-fatal if collation/name mismatch exists
            }
        }

        if (!hasColumn(con, "appointments", "notes")) {
            try (Statement st = con.createStatement()) {
                st.executeUpdate("ALTER TABLE appointments ADD COLUMN notes TEXT NULL");
            }
        }
    }

    private static void ensureAuditLogTable(Connection con) throws SQLException {
        try (Statement st = con.createStatement()) {
            st.executeUpdate(
                "CREATE TABLE IF NOT EXISTS audit_logs (" +
                "log_id INT AUTO_INCREMENT PRIMARY KEY, " +
                "admin_username VARCHAR(50) NOT NULL, " +
                "action VARCHAR(50) NOT NULL, " +
                "entity_type VARCHAR(40) NOT NULL, " +
                "entity_id VARCHAR(50) NULL, " +
                "details VARCHAR(255) NULL, " +
                "created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP)"
            );
        }
    }

    private static boolean hasColumn(Connection con, String tableName, String columnName) throws SQLException {
        DatabaseMetaData md = con.getMetaData();
        String catalog = con.getCatalog();
        try (ResultSet rs = md.getColumns(catalog, null, tableName, columnName)) {
            if (rs.next()) {
                return true;
            }
        }
        try (ResultSet rs = md.getColumns(catalog, null, tableName.toUpperCase(), columnName.toUpperCase())) {
            return rs.next();
        }
    }
}
