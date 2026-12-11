package com.hospital.dao;

import com.hospital.DBConnection;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.Timestamp;
import java.util.ArrayList;
import java.util.List;

/**
 * Data access object for hospital audit trail entries.
 */
public final class AuditDao {

    public static final class AuditEntry {
        public int logId;
        public String username;
        public String action;
        public String entityType;
        public String entityId;
        public String details;
        public Timestamp createdAt;
    }

    private AuditDao() {
    }

    public static void log(String username, String action, String entityType, String entityId, String details) {
        String user = (username == null || username.trim().isEmpty()) ? "system" : username.trim();
        String trimmedDetails = details != null && details.length() > 250
            ? details.substring(0, 250) : details;
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(
                 "INSERT INTO audit_logs (admin_username, action, entity_type, entity_id, details) VALUES (?, ?, ?, ?, ?)")) {
            ps.setString(1, user);
            ps.setString(2, action);
            ps.setString(3, entityType);
            ps.setString(4, entityId);
            ps.setString(5, trimmedDetails);
            ps.executeUpdate();
        } catch (Exception ignored) {
            // Audit failure should never abort clinical/admin operations
        }
    }

    public static List<AuditEntry> findRecent(int limit) {
        List<AuditEntry> list = new ArrayList<AuditEntry>();
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(
                 "SELECT log_id, admin_username, action, entity_type, entity_id, details, created_at " +
                 "FROM audit_logs ORDER BY log_id DESC LIMIT ?")) {
            ps.setInt(1, Math.max(1, Math.min(limit, 100)));
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    AuditEntry e = new AuditEntry();
                    e.logId = rs.getInt("log_id");
                    e.username = rs.getString("admin_username");
                    e.action = rs.getString("action");
                    e.entityType = rs.getString("entity_type");
                    e.entityId = rs.getString("entity_id");
                    e.details = rs.getString("details");
                    e.createdAt = rs.getTimestamp("created_at");
                    list.add(e);
                }
            }
        } catch (Exception ignored) {
        }
        return list;
    }
}
