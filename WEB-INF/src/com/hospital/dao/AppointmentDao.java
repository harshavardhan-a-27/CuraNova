package com.hospital.dao;

import com.hospital.DBConnection;
import java.sql.Connection;
import java.sql.Date;
import java.sql.PreparedStatement;
import java.sql.ResultSet;
import java.sql.SQLException;
import java.sql.Statement;
import java.sql.Time;
import java.sql.Types;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashSet;
import java.util.List;
import java.util.Set;

/**
 * Data access object for appointments, dashboard metrics, and slot availability.
 */
public final class AppointmentDao {

    public static final Set<String> VALID_STATUSES = new HashSet<String>(
        Arrays.asList("Scheduled", "Checked-In", "Completed", "Cancelled", "No-Show")
    );

    public static final class Appointment {
        public int id;
        public Integer patientId;
        public String patientCode;
        public String patientName;
        public String phone;
        public Integer doctorId;
        public String doctor;
        public Date appointmentDate;
        public Time appointmentTime;
        public String reason;
        public String status;
        public String notes;
    }

    public static final class DashboardStats {
        public int totalPatients;
        public int totalAppointments;
        public int upcomingAppointments;
        public int completedAppointments;
        public final List<String> doctorNames = new ArrayList<String>();
        public final List<Integer> doctorCounts = new ArrayList<Integer>();
        public int maxDoctorCount = 1;
    }

    public static final class SlotInfo {
        public String timeValue;
        public String label;
        public boolean booked;
    }

    private AppointmentDao() {
    }

    public static DashboardStats getDashboardStats() throws SQLException {
        DashboardStats stats = new DashboardStats();
        try (Connection con = DBConnection.getConnection()) {
            try (PreparedStatement ps = con.prepareStatement("SELECT COUNT(*) FROM patients");
                 ResultSet rs = ps.executeQuery()) {
                if (rs.next()) stats.totalPatients = rs.getInt(1);
            }
            String aggSql =
                "SELECT COUNT(*) AS total, " +
                "SUM(CASE WHEN status = 'Completed' THEN 1 ELSE 0 END) AS completed, " +
                "SUM(CASE WHEN status IN ('Scheduled', 'Checked-In') THEN 1 ELSE 0 END) AS upcoming " +
                "FROM appointments";
            try (PreparedStatement ps = con.prepareStatement(aggSql);
                 ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    stats.totalAppointments = rs.getInt("total");
                    stats.completedAppointments = rs.getInt("completed");
                    stats.upcomingAppointments = rs.getInt("upcoming");
                }
            }
            String docSql =
                "SELECT doctor, COUNT(*) AS total FROM appointments GROUP BY doctor ORDER BY total DESC";
            try (PreparedStatement ps = con.prepareStatement(docSql);
                 ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    stats.doctorNames.add(rs.getString("doctor"));
                    int c = rs.getInt("total");
                    stats.doctorCounts.add(c);
                    if (c > stats.maxDoctorCount) stats.maxDoctorCount = c;
                }
            }
        }
        return stats;
    }

    public static List<Appointment> findToday() throws SQLException {
        String sql =
            "SELECT a.id, a.patient_id, p.patient_code, a.patient_name, a.phone, a.doctor_id, a.doctor, " +
            "a.appointment_date, a.appointment_time, a.reason, a.status, a.notes " +
            "FROM appointments a LEFT JOIN patients p ON p.patient_id = a.patient_id " +
            "WHERE a.appointment_date = CURRENT_DATE ORDER BY a.appointment_time ASC";
        return queryList(sql);
    }

    public static List<Appointment> findRecent(int limit) throws SQLException {
        String sql =
            "SELECT a.id, a.patient_id, p.patient_code, a.patient_name, a.phone, a.doctor_id, a.doctor, " +
            "a.appointment_date, a.appointment_time, a.reason, a.status, a.notes " +
            "FROM appointments a LEFT JOIN patients p ON p.patient_id = a.patient_id " +
            "ORDER BY a.appointment_date DESC, a.appointment_time DESC, a.id DESC LIMIT ?";
        List<Appointment> list = new ArrayList<Appointment>();
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setInt(1, Math.max(1, limit));
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(mapRow(rs));
                }
            }
        }
        return list;
    }

    public static List<Appointment> findByPatientId(int patientId) throws SQLException {
        String sql =
            "SELECT a.id, a.patient_id, p.patient_code, a.patient_name, a.phone, a.doctor_id, a.doctor, " +
            "a.appointment_date, a.appointment_time, a.reason, a.status, a.notes " +
            "FROM appointments a LEFT JOIN patients p ON p.patient_id = a.patient_id " +
            "WHERE a.patient_id = ? ORDER BY a.appointment_date DESC, a.appointment_time DESC, a.id DESC";
        List<Appointment> list = new ArrayList<Appointment>();
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setInt(1, patientId);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(mapRow(rs));
                }
            }
        }
        return list;
    }

    public static int countFiltered(String search, String doctorFilter, String dateFilter, String statusFilter)
            throws SQLException {
        StringBuilder sql = new StringBuilder(
            "SELECT COUNT(*) FROM appointments a LEFT JOIN patients p ON p.patient_id = a.patient_id WHERE 1=1"
        );
        List<Object> params = new ArrayList<Object>();
        appendFilters(sql, params, search, doctorFilter, dateFilter, statusFilter);

        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql.toString())) {
            bindParams(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                return rs.next() ? rs.getInt(1) : 0;
            }
        }
    }

    public static List<Appointment> findFiltered(String search, String doctorFilter, String dateFilter,
            String statusFilter, int limit, int offset) throws SQLException {
        StringBuilder sql = new StringBuilder(
            "SELECT a.id, a.patient_id, p.patient_code, a.patient_name, a.phone, a.doctor_id, a.doctor, " +
            "a.appointment_date, a.appointment_time, a.reason, a.status, a.notes " +
            "FROM appointments a LEFT JOIN patients p ON p.patient_id = a.patient_id WHERE 1=1"
        );
        List<Object> params = new ArrayList<Object>();
        appendFilters(sql, params, search, doctorFilter, dateFilter, statusFilter);
        sql.append(" ORDER BY a.appointment_date ASC, a.appointment_time ASC, a.id ASC LIMIT ? OFFSET ?");
        params.add(Integer.valueOf(Math.max(1, Math.min(limit, 500))));
        params.add(Integer.valueOf(Math.max(0, offset)));

        List<Appointment> list = new ArrayList<Appointment>();
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql.toString())) {
            bindParams(ps, params);
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    list.add(mapRow(rs));
                }
            }
        }
        return list;
    }

    public static List<String> findDistinctDoctorsInAppointments() throws SQLException {
        List<String> doctors = new ArrayList<String>();
        String sql =
            "SELECT DISTINCT doctor_name FROM (" +
            "  SELECT doctor_name FROM doctors " +
            "  UNION " +
            "  SELECT DISTINCT doctor AS doctor_name FROM appointments WHERE doctor IS NOT NULL" +
            ") t ORDER BY doctor_name ASC";
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                doctors.add(rs.getString(1));
            }
        }
        return doctors;
    }

    public static String book(String patientCode, String doctorName, LocalDate date, LocalTime time,
            String reason, String actor) throws SQLException {
        try (Connection con = DBConnection.getConnection()) {
            int patientId;
            String patientName;
            String phone;
            try (PreparedStatement ps = con.prepareStatement(
                    "SELECT patient_id, patient_name, phone FROM patients WHERE patient_code=?")) {
                ps.setString(1, patientCode.trim());
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next()) {
                        return "PATIENT_NOT_FOUND";
                    }
                    patientId = rs.getInt("patient_id");
                    patientName = rs.getString("patient_name");
                    phone = rs.getString("phone");
                }
            }

            int doctorId;
            try (PreparedStatement ps = con.prepareStatement(
                    "SELECT doctor_id, start_time, end_time, status FROM doctors WHERE doctor_name=?")) {
                ps.setString(1, doctorName.trim());
                try (ResultSet rs = ps.executeQuery()) {
                    if (!rs.next() || !"Available".equalsIgnoreCase(rs.getString("status"))) {
                        return "DOCTOR_UNAVAILABLE";
                    }
                    doctorId = rs.getInt("doctor_id");
                    Time start = rs.getTime("start_time");
                    Time end = rs.getTime("end_time");
                    if (start == null || end == null) {
                        return "HOURS_NOT_CONFIGURED";
                    }
                    if (time.isBefore(start.toLocalTime()) || !time.isBefore(end.toLocalTime())) {
                        return "OUTSIDE_HOURS";
                    }
                }
            }

            try (PreparedStatement ps = con.prepareStatement(
                    "SELECT COUNT(*) FROM appointments WHERE doctor=? AND appointment_date=? AND appointment_time=? AND status <> 'Cancelled'")) {
                ps.setString(1, doctorName.trim());
                ps.setDate(2, Date.valueOf(date));
                ps.setTime(3, Time.valueOf(time));
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next() && rs.getInt(1) > 0) {
                        return "SLOT_TAKEN";
                    }
                }
            }

            String insertSql =
                "INSERT INTO appointments (patient_id, patient_name, phone, doctor_id, doctor, appointment_date, appointment_time, reason, status) " +
                "VALUES (?, ?, ?, ?, ?, ?, ?, ?, 'Scheduled')";
            try (PreparedStatement ps = con.prepareStatement(insertSql, Statement.RETURN_GENERATED_KEYS)) {
                ps.setInt(1, patientId);
                ps.setString(2, patientName);
                ps.setString(3, phone);
                ps.setInt(4, doctorId);
                ps.setString(5, doctorName.trim());
                ps.setDate(6, Date.valueOf(date));
                ps.setTime(7, Time.valueOf(time));
                ps.setString(8, reason.trim());
                ps.executeUpdate();
                try (ResultSet keys = ps.getGeneratedKeys()) {
                    String idStr = keys.next() ? String.valueOf(keys.getInt(1)) : "";
                    AuditDao.log(actor, "CREATE", "APPOINTMENT", idStr,
                        "Booked " + patientCode.trim() + " with " + doctorName.trim() + " on " + date + " " + time);
                }
            }
            return "OK";
        }
    }

    public static String updateAppointment(int id, String name, String phone, String doctorName,
            LocalDate date, LocalTime time, String reason, String status, String notes, String actor)
            throws SQLException {
        String cleanStatus = (status != null && VALID_STATUSES.contains(status)) ? status : null;
        try (Connection con = DBConnection.getConnection()) {
            Integer doctorId = null;
            try (PreparedStatement ps = con.prepareStatement(
                    "SELECT doctor_id, start_time, end_time FROM doctors WHERE doctor_name=?")) {
                ps.setString(1, doctorName.trim());
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        doctorId = Integer.valueOf(rs.getInt("doctor_id"));
                        Time start = rs.getTime("start_time");
                        Time end = rs.getTime("end_time");
                        if (time != null && start != null && end != null) {
                            if (time.isBefore(start.toLocalTime()) || !time.isBefore(end.toLocalTime())) {
                                return "OUTSIDE_HOURS";
                            }
                        }
                    }
                }
            }

            if (time != null && !"Cancelled".equals(cleanStatus)) {
                try (PreparedStatement ps = con.prepareStatement(
                        "SELECT COUNT(*) FROM appointments WHERE doctor=? AND appointment_date=? AND appointment_time=? AND id <> ? AND status <> 'Cancelled'")) {
                    ps.setString(1, doctorName.trim());
                    ps.setDate(2, Date.valueOf(date));
                    ps.setTime(3, Time.valueOf(time));
                    ps.setInt(4, id);
                    try (ResultSet rs = ps.executeQuery()) {
                        if (rs.next() && rs.getInt(1) > 0) {
                            return "SLOT_TAKEN";
                        }
                    }
                }
            }

            String sql =
                "UPDATE appointments SET patient_name=?, phone=?, doctor_id=?, doctor=?, " +
                "appointment_date=?, appointment_time=?, reason=?, " +
                "status=COALESCE(?, status), notes=COALESCE(?, notes) WHERE id=?";
            try (PreparedStatement ps = con.prepareStatement(sql)) {
                ps.setString(1, name.trim());
                ps.setString(2, phone.trim());
                if (doctorId == null) ps.setNull(3, Types.INTEGER); else ps.setInt(3, doctorId.intValue());
                ps.setString(4, doctorName.trim());
                ps.setDate(5, Date.valueOf(date));
                if (time == null) ps.setNull(6, Types.TIME); else ps.setTime(6, Time.valueOf(time));
                ps.setString(7, reason == null ? "" : reason.trim());
                if (cleanStatus == null) ps.setNull(8, Types.VARCHAR); else ps.setString(8, cleanStatus);
                if (notes == null) ps.setNull(9, Types.VARCHAR); else ps.setString(9, notes.trim());
                ps.setInt(10, id);
                int updated = ps.executeUpdate();
                if (updated > 0) {
                    AuditDao.log(actor, "UPDATE", "APPOINTMENT", String.valueOf(id),
                        "Updated appointment #" + id + " (" + doctorName.trim() + " on " + date + ")");
                    return "OK";
                }
                return "NOT_FOUND";
            }
        }
    }

    public static boolean updateStatusAndNotes(int id, String status, String notes, String actor) throws SQLException {
        if (status == null || !VALID_STATUSES.contains(status)) {
            return false;
        }
        String sql = "UPDATE appointments SET status=?, notes=COALESCE(?, notes) WHERE id=?";
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql)) {
            ps.setString(1, status);
            if (notes == null) ps.setNull(2, Types.VARCHAR); else ps.setString(2, notes.trim());
            ps.setInt(3, id);
            int updated = ps.executeUpdate();
            if (updated > 0) {
                AuditDao.log(actor, "STATUS_CHANGE", "APPOINTMENT", String.valueOf(id), "Set status to " + status);
            }
            return updated > 0;
        }
    }

    public static boolean delete(int id, String actor) throws SQLException {
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement("DELETE FROM appointments WHERE id=?")) {
            ps.setInt(1, id);
            int count = ps.executeUpdate();
            if (count > 0) {
                AuditDao.log(actor, "DELETE", "APPOINTMENT", String.valueOf(id), "Deleted appointment #" + id);
            }
            return count > 0;
        }
    }

    public static List<SlotInfo> getAvailableSlots(String doctorName, LocalDate date) throws SQLException {
        List<SlotInfo> slots = new ArrayList<SlotInfo>();
        DoctorDao.Doctor doc = DoctorDao.findByName(doctorName);
        if (doc == null || doc.startTime == null || doc.endTime == null || !"Available".equalsIgnoreCase(doc.status)) {
            return slots;
        }
        Set<LocalTime> taken = new HashSet<LocalTime>();
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(
                 "SELECT appointment_time FROM appointments WHERE doctor=? AND appointment_date=? AND status <> 'Cancelled'")) {
            ps.setString(1, doc.doctorName);
            ps.setDate(2, Date.valueOf(date));
            try (ResultSet rs = ps.executeQuery()) {
                while (rs.next()) {
                    Time t = rs.getTime("appointment_time");
                    if (t != null) taken.add(t.toLocalTime().withSecond(0).withNano(0));
                }
            }
        }
        LocalTime cursor = doc.startTime.toLocalTime().withSecond(0).withNano(0);
        LocalTime end = doc.endTime.toLocalTime().withSecond(0).withNano(0);
        boolean isToday = LocalDate.now().equals(date);
        LocalTime now = LocalTime.now();

        while (cursor.isBefore(end)) {
            SlotInfo s = new SlotInfo();
            s.timeValue = String.format("%02d:%02d", cursor.getHour(), cursor.getMinute());
            int hr12 = cursor.getHour() % 12 == 0 ? 12 : cursor.getHour() % 12;
            String ampm = cursor.getHour() < 12 ? "AM" : "PM";
            s.label = String.format("%02d:%02d %s", hr12, cursor.getMinute(), ampm);
            s.booked = taken.contains(cursor) || (isToday && !cursor.isAfter(now));
            slots.add(s);
            cursor = cursor.plusMinutes(30);
        }
        return slots;
    }

    private static List<Appointment> queryList(String sql) throws SQLException {
        List<Appointment> list = new ArrayList<Appointment>();
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(sql);
             ResultSet rs = ps.executeQuery()) {
            while (rs.next()) {
                list.add(mapRow(rs));
            }
        }
        return list;
    }

    private static void appendFilters(StringBuilder sql, List<Object> params, String search,
            String doctorFilter, String dateFilter, String statusFilter) {
        if (search != null && !search.trim().isEmpty()) {
            String kw = "%" + search.trim() + "%";
            sql.append(" AND (a.patient_name LIKE ? OR a.phone LIKE ? OR CAST(a.id AS CHAR) LIKE ? OR p.patient_code LIKE ?)");
            params.add(kw);
            params.add(kw);
            params.add(kw);
            params.add(kw);
        }
        if (doctorFilter != null && !doctorFilter.trim().isEmpty()) {
            sql.append(" AND a.doctor = ?");
            params.add(doctorFilter.trim());
        }
        if (dateFilter != null && !dateFilter.trim().isEmpty()) {
            sql.append(" AND a.appointment_date = ?");
            params.add(Date.valueOf(dateFilter.trim()));
        }
        if (statusFilter != null && !statusFilter.trim().isEmpty()) {
            sql.append(" AND a.status = ?");
            params.add(statusFilter.trim());
        }
    }

    private static void bindParams(PreparedStatement ps, List<Object> params) throws SQLException {
        for (int i = 0; i < params.size(); i++) {
            Object val = params.get(i);
            if (val instanceof Date) {
                ps.setDate(i + 1, (Date) val);
            } else if (val instanceof Integer) {
                ps.setInt(i + 1, ((Integer) val).intValue());
            } else {
                ps.setString(i + 1, String.valueOf(val));
            }
        }
    }

    private static Appointment mapRow(ResultSet rs) throws SQLException {
        Appointment a = new Appointment();
        a.id = rs.getInt("id");
        int pid = rs.getInt("patient_id");
        a.patientId = rs.wasNull() ? null : Integer.valueOf(pid);
        a.patientCode = rs.getString("patient_code");
        a.patientName = rs.getString("patient_name");
        a.phone = rs.getString("phone");
        int did = rs.getInt("doctor_id");
        a.doctorId = rs.wasNull() ? null : Integer.valueOf(did);
        a.doctor = rs.getString("doctor");
        a.appointmentDate = rs.getDate("appointment_date");
        a.appointmentTime = rs.getTime("appointment_time");
        a.reason = rs.getString("reason");
        a.status = rs.getString("status");
        a.notes = rs.getString("notes");
        return a;
    }
}
