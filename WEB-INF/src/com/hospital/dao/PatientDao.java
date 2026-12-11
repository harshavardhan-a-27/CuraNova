package com.hospital.dao;

import com.hospital.DBConnection;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.sql.Types;
import java.util.ArrayList;
import java.util.List;

/**
 * Data access object for patient registration, lookup, search, and deletion.
 */
public final class PatientDao {

    public static final class Patient {
        public int patientId;
        public String patientCode;
        public String patientName;
        public Date dob;
        public String gender;
        public String phone;
        public String address;
    }

    private PatientDao() {
    }

    public static Patient findById(int id) throws SQLException {
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(
                 "SELECT patient_id, patient_code, patient_name, dob, gender, phone, address " +
                 "FROM patients WHERE patient_id=?")) {
            ps.setInt(1, id);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapRow(rs) : null;
            }
        }
    }

    public static Patient findByCode(String code) throws SQLException {
        if (code == null || code.trim().isEmpty()) return null;
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(
                 "SELECT patient_id, patient_code, patient_name, dob, gender, phone, address " +
                 "FROM patients WHERE patient_code=?")) {
            ps.setString(1, code.trim());
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapRow(rs) : null;
            }
        }
    }

    public static int countSearch(String search) throws SQLException {
        boolean searching = search != null && !search.trim().isEmpty();
        String sql = "SELECT COUNT(*) FROM patients" +
            (searching ? " WHERE patient_code LIKE ? OR patient_name LIKE ? OR phone LIKE ? OR CAST(patient_id AS CHAR) LIKE ?" : "");
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            if (searching) {
                String kw = "%" + search.trim() + "%";
                ps.setString(1, kw);
                ps.setString(2, kw);
                ps.setString(3, kw);
                ps.setString(4, kw);
            }
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    public static List<Patient> search(String search, int limit, int offset) throws SQLException {
        boolean searching = search != null && !search.trim().isEmpty();
        StringBuilder sql = new StringBuilder(
            "SELECT patient_id, patient_code, patient_name, dob, gender, phone, address FROM patients"
        );
        if (searching) {
            sql.append(" WHERE patient_code LIKE ? OR patient_name LIKE ? OR phone LIKE ? OR CAST(patient_id AS CHAR) LIKE ?");
        }
        sql.append(" ORDER BY patient_id ASC LIMIT ? OFFSET ?");

        List<Patient> list = new ArrayList<Patient>();
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql.toString())) {
            int idx = 1;
            if (searching) {
                String kw = "%" + search.trim() + "%";
                ps.setString(idx++, kw);
                ps.setString(idx++, kw);
                ps.setString(idx++, kw);
                ps.setString(idx++, kw);
            }
            ps.setInt(idx++, Math.max(1, Math.min(limit, 200)));
            ps.setInt(idx, Math.max(0, offset));
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(mapRow(rs));
                }
            }
        }
        return list;
    }

    public static String create(String name, Date dob, String gender, String phone, String address, String actor)
            throws SQLException {
        String code = "PAT" + System.currentTimeMillis();
        String sql = "INSERT INTO patients (patient_code, patient_name, dob, gender, phone, address) VALUES (?, ?, ?, ?, ?, ?)";
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
            ps.setString(1, code);
            ps.setString(2, name.trim());
            if (dob == null) ps.setNull(3, Types.DATE); else ps.setDate(3, dob);
            ps.setString(4, gender);
            ps.setString(5, phone);
            ps.setString(6, address);
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                String idStr = keys.next() ? String.valueOf(keys.getInt(1)) : code;
                AuditDao.log(actor, "CREATE", "PATIENT", idStr, "Registered patient " + code + " (" + name.trim() + ")");
            }
        }
        return code;
    }

    public static boolean update(int id, String name, Date dob, String gender, String phone, String address, String actor)
            throws SQLException {
        String sql = "UPDATE patients SET patient_name=?, dob=?, gender=?, phone=?, address=? WHERE patient_id=?";
        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);
            try {
                int updated;
                try (PreparedStatement ps = con.prepareStatement(sql)) {
                    ps.setString(1, name.trim());
                    if (dob == null) ps.setNull(2, Types.DATE); else ps.setDate(2, dob);
                    ps.setString(3, gender);
                    ps.setString(4, phone);
                    ps.setString(5, address);
                    ps.setInt(6, id);
                    updated = ps.executeUpdate();
                }
                if (updated > 0) {
                    // Keep denormalized appointment snapshots synchronized with patient edits
                    try (PreparedStatement syncPs = con.prepareStatement(
                            "UPDATE appointments SET patient_name=?, phone=? WHERE patient_id=?")) {
                        syncPs.setString(1, name.trim());
                        syncPs.setString(2, phone);
                        syncPs.setInt(3, id);
                        syncPs.executeUpdate();
                    }
                    AuditDao.log(actor, "UPDATE", "PATIENT", String.valueOf(id), "Updated patient " + name.trim());
                }
                con.commit();
                return updated > 0;
            } catch (SQLException e) {
                con.rollback();
                throw e;
            } finally {
                con.setAutoCommit(true);
            }
        }
    }

    public static String deleteIfNoAppointments(int id, String actor) throws SQLException {
        try (Connection con = DBConnection.getConnection()) {
            try (PreparedStatement chk = con.prepareStatement(
                    "SELECT COUNT(*) FROM appointments WHERE patient_id=?")) {
                chk.setInt(1, id);
                try (ResultSet rs = chk.executeQuery()) {
                    if (rs.next() && rs.getInt(1) > 0) {
                        return "HAS_APPOINTMENTS";
                    }
                }
            }
            try (PreparedStatement del = con.prepareStatement("DELETE FROM patients WHERE patient_id=?")) {
                del.setInt(1, id);
                int count = del.executeUpdate();
                if (count > 0) {
                    AuditDao.log(actor, "DELETE", "PATIENT", String.valueOf(id), "Deleted patient #" + id);
                    return "OK";
                }
                return "NOT_FOUND";
            }
        }
    }

    private static Patient mapRow(ResultSet rs) throws SQLException {
        Patient p = new Patient();
        p.patientId = rs.getInt("patient_id");
        p.patientCode = rs.getString("patient_code");
        p.patientName = rs.getString("patient_name");
        p.dob = rs.getDate("dob");
        p.gender = rs.getString("gender");
        p.phone = rs.getString("phone");
        p.address = rs.getString("address");
        return p;
    }
}
