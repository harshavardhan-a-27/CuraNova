package com.hospital.dao;

import com.hospital.DBConnection;
import java.sql.Connection;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.sql.Time;
import java.util.ArrayList;
import java.util.List;

/**
 * Data access object for hospital doctors and availability schedules.
 */
public final class DoctorDao {

    public static final class Doctor {
        public int doctorId;
        public String doctorName;
        public String specialization;
        public Time startTime;
        public Time endTime;
        public String status;
        public int appointmentCount;
    }

    private DoctorDao() {
    }

    public static List<Doctor> findAllWithLoad() throws SQLException {
        List<Doctor> list = new ArrayList<Doctor>();
        String sql =
            "SELECT d.doctor_id, d.doctor_name, d.specialization, d.start_time, d.end_time, d.status, " +
            "(SELECT COUNT(*) FROM appointments a WHERE a.doctor_id = d.doctor_id OR (a.doctor_id IS NULL AND a.doctor = d.doctor_name)) AS appts " +
            "FROM doctors d ORDER BY d.doctor_name ASC";
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                Doctor d = mapRow(rs);
                d.appointmentCount = rs.getInt("appts");
                list.add(d);
            }
        }
        return list;
    }

    public static List<Doctor> findAvailable() throws SQLException {
        List<Doctor> list = new ArrayList<Doctor>();
        String sql = "SELECT doctor_id, doctor_name, specialization, start_time, end_time, status " +
                     "FROM doctors WHERE status='Available' ORDER BY doctor_name ASC";
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                list.add(mapRow(rs));
            }
        }
        return list;
    }

    public static Doctor findByName(String doctorName) throws SQLException {
        if (doctorName == null || doctorName.trim().isEmpty()) return null;
        String sql = "SELECT doctor_id, doctor_name, specialization, start_time, end_time, status " +
                     "FROM doctors WHERE doctor_name=?";
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setString(1, doctorName.trim());
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapRow(rs) : null;
            }
        }
    }

    public static Doctor findById(int doctorId) throws SQLException {
        String sql = "SELECT doctor_id, doctor_name, specialization, start_time, end_time, status " +
                     "FROM doctors WHERE doctor_id=?";
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setInt(1, doctorId);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? mapRow(rs) : null;
            }
        }
    }

    public static int create(String name, String specialization, Time startTime, Time endTime, String status, String actor)
            throws SQLException {
        String cleanStatus = "On Leave".equalsIgnoreCase(status) ? "On Leave" : "Available";
        String sql = "INSERT INTO doctors (doctor_name, specialization, start_time, end_time, status) VALUES (?, ?, ?, ?, ?)";
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS)) {
            ps.setString(1, name.trim());
            ps.setString(2, specialization == null ? "" : specialization.trim());
            ps.setTime(3, startTime);
            ps.setTime(4, endTime);
            ps.setString(5, cleanStatus);
            ps.executeUpdate();
            try (ResultSet keys = ps.getGeneratedKeys()) {
                int id = keys.next() ? keys.getInt(1) : 0;
                AuditDao.log(actor, "CREATE", "DOCTOR", String.valueOf(id), "Added doctor " + name.trim());
                return id;
            }
        }
    }

    public static boolean update(int id, String name, String specialization, Time startTime, Time endTime, String status, String actor)
            throws SQLException {
        String cleanStatus = "On Leave".equalsIgnoreCase(status) ? "On Leave" : "Available";
        try (Connection con = DBConnection.getConnection()) {
            con.setAutoCommit(false);
            try {
                int updated;
                try (PreparedStatement ps = con.prepareStatement(
                        "UPDATE doctors SET doctor_name=?, specialization=?, start_time=?, end_time=?, status=? WHERE doctor_id=?")) {
                    ps.setString(1, name.trim());
                    ps.setString(2, specialization == null ? "" : specialization.trim());
                    ps.setTime(3, startTime);
                    ps.setTime(4, endTime);
                    ps.setString(5, cleanStatus);
                    ps.setInt(6, id);
                    updated = ps.executeUpdate();
                }
                if (updated > 0) {
                    try (PreparedStatement syncPs = con.prepareStatement(
                            "UPDATE appointments SET doctor=? WHERE doctor_id=?")) {
                        syncPs.setString(1, name.trim());
                        syncPs.setInt(2, id);
                        syncPs.executeUpdate();
                    }
                    AuditDao.log(actor, "UPDATE", "DOCTOR", String.valueOf(id), "Updated doctor " + name.trim() + " (" + cleanStatus + ")");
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

    private static Doctor mapRow(ResultSet rs) throws SQLException {
        Doctor d = new Doctor();
        d.doctorId = rs.getInt("doctor_id");
        d.doctorName = rs.getString("doctor_name");
        d.specialization = rs.getString("specialization");
        d.startTime = rs.getTime("start_time");
        d.endTime = rs.getTime("end_time");
        d.status = rs.getString("status");
        return d;
    }
}
