package com.hospital.servlet;

import com.hospital.dao.AppointmentDao;
import com.hospital.dao.DoctorDao;
import com.hospital.dao.PatientDao;
import com.hospital.util.WebUtil;
import java.io.IOException;
import java.io.PrintWriter;
import java.sql.Time;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.List;
import javax.servlet.ServletException;
import javax.servlet.http.HttpServlet;
import javax.servlet.http.HttpServletRequest;
import javax.servlet.http.HttpServletResponse;
import javax.servlet.http.HttpSession;

/**
 * JSON & CSV API servlet supporting patient autocomplete, live doctor slot
 * availability, doctor CRUD, appointment status/notes updates, and CSV export.
 */
public class ApiServlet extends HttpServlet {

    @Override
    protected void doGet(HttpServletRequest req, HttpServletResponse res) throws ServletException, IOException {
        String path = req.getPathInfo();
        if (path == null) {
            sendJsonError(res, 404, "Endpoint not found.");
            return;
        }
        try {
            if ("/patients".equals(path)) {
                handlePatientSearch(req, res);
            } else if ("/slots".equals(path)) {
                handleSlots(req, res);
            } else if ("/export/appointments".equals(path)) {
                handleExportAppointments(req, res);
            } else {
                sendJsonError(res, 404, "Endpoint not found.");
            }
        } catch (Exception e) {
            getServletContext().log("API GET error on " + path, e);
            sendJsonError(res, 500, "Unable to process request.");
        }
    }

    @Override
    protected void doPost(HttpServletRequest req, HttpServletResponse res) throws ServletException, IOException {
        String path = req.getPathInfo();
        if (path == null) {
            sendJsonError(res, 404, "Endpoint not found.");
            return;
        }
        HttpSession session = req.getSession(false);
        String actor = session != null ? (String) session.getAttribute("adminUser") : "admin";
        try {
            if ("/doctors".equals(path)) {
                handleDoctorSave(req, res, actor);
            } else if ("/appointments/status".equals(path)) {
                handleAppointmentStatus(req, res, actor);
            } else {
                sendJsonError(res, 404, "Endpoint not found.");
            }
        } catch (Exception e) {
            getServletContext().log("API POST error on " + path, e);
            sendJsonError(res, 500, "Unable to process request.");
        }
    }

    private void handlePatientSearch(HttpServletRequest req, HttpServletResponse res) throws Exception {
        String q = WebUtil.trimToEmpty(req.getParameter("q"));
        List<PatientDao.Patient> patients = PatientDao.search(q, 10, 0);
        res.setContentType("application/json;charset=UTF-8");
        PrintWriter out = res.getWriter();
        StringBuilder sb = new StringBuilder("[");
        for (int i = 0; i < patients.size(); i++) {
            PatientDao.Patient p = patients.get(i);
            if (i > 0) sb.append(',');
            sb.append("{\"id\":").append(p.patientId)
              .append(",\"code\":\"").append(WebUtil.escJson(p.patientCode)).append('"')
              .append(",\"name\":\"").append(WebUtil.escJson(p.patientName)).append('"')
              .append(",\"phone\":\"").append(WebUtil.escJson(p.phone)).append('"')
              .append(",\"gender\":\"").append(WebUtil.escJson(p.gender)).append('"')
              .append('}');
        }
        sb.append(']');
        out.write(sb.toString());
    }

    private void handleSlots(HttpServletRequest req, HttpServletResponse res) throws Exception {
        String doctor = WebUtil.trimToEmpty(req.getParameter("doctor"));
        String dateStr = WebUtil.trimToEmpty(req.getParameter("date"));
        res.setContentType("application/json;charset=UTF-8");
        if (doctor.isEmpty() || dateStr.isEmpty()) {
            res.getWriter().write("{\"slots\":[]}");
            return;
        }
        LocalDate date;
        try {
            date = LocalDate.parse(dateStr);
        } catch (Exception e) {
            sendJsonError(res, 400, "Invalid date format.");
            return;
        }
        DoctorDao.Doctor doc = DoctorDao.findByName(doctor);
        List<AppointmentDao.SlotInfo> slots = AppointmentDao.getAvailableSlots(doctor, date);
        StringBuilder sb = new StringBuilder("{");
        if (doc != null) {
            sb.append("\"doctor\":\"").append(WebUtil.escJson(doc.doctorName)).append('"')
              .append(",\"hours\":\"")
              .append(doc.startTime != null ? doc.startTime.toString().substring(0, 5) : "")
              .append(" - ")
              .append(doc.endTime != null ? doc.endTime.toString().substring(0, 5) : "")
              .append("\",");
        }
        sb.append("\"slots\":[");
        for (int i = 0; i < slots.size(); i++) {
            AppointmentDao.SlotInfo s = slots.get(i);
            if (i > 0) sb.append(',');
            sb.append("{\"time\":\"").append(WebUtil.escJson(s.timeValue)).append('"')
              .append(",\"label\":\"").append(WebUtil.escJson(s.label)).append('"')
              .append(",\"booked\":").append(s.booked)
              .append('}');
        }
        sb.append("]}");
        res.getWriter().write(sb.toString());
    }

    private void handleDoctorSave(HttpServletRequest req, HttpServletResponse res, String actor) throws Exception {
        Integer id = WebUtil.parseIntOrNull(req.getParameter("doctor_id"));
        String name = WebUtil.trimToEmpty(req.getParameter("doctor_name"));
        String spec = WebUtil.trimToEmpty(req.getParameter("specialization"));
        String startStr = WebUtil.trimToEmpty(req.getParameter("start_time"));
        String endStr = WebUtil.trimToEmpty(req.getParameter("end_time"));
        String status = WebUtil.trimToEmpty(req.getParameter("status"));

        if (name.isEmpty() || startStr.isEmpty() || endStr.isEmpty()) {
            sendJsonError(res, 400, "Doctor name and working hours are required.");
            return;
        }
        LocalTime st;
        LocalTime et;
        try {
            st = LocalTime.parse(startStr.length() == 5 ? startStr + ":00" : startStr);
            et = LocalTime.parse(endStr.length() == 5 ? endStr + ":00" : endStr);
        } catch (Exception e) {
            sendJsonError(res, 400, "Invalid working time format.");
            return;
        }
        if (!et.isAfter(st)) {
            sendJsonError(res, 400, "End time must be after start time.");
            return;
        }
        if (id == null) {
            int newId = DoctorDao.create(name, spec, Time.valueOf(st), Time.valueOf(et), status, actor);
            res.setContentType("application/json;charset=UTF-8");
            res.getWriter().write("{\"ok\":true,\"doctorId\":" + newId + "}");
        } else {
            boolean ok = DoctorDao.update(id.intValue(), name, spec, Time.valueOf(st), Time.valueOf(et), status, actor);
            if (!ok) {
                sendJsonError(res, 404, "Doctor not found.");
                return;
            }
            res.setContentType("application/json;charset=UTF-8");
            res.getWriter().write("{\"ok\":true}");
        }
    }

    private void handleAppointmentStatus(HttpServletRequest req, HttpServletResponse res, String actor) throws Exception {
        Integer id = WebUtil.parseIntOrNull(req.getParameter("id"));
        String status = WebUtil.trimToEmpty(req.getParameter("status"));
        String notes = req.getParameter("notes");
        if (id == null || !AppointmentDao.VALID_STATUSES.contains(status)) {
            sendJsonError(res, 400, "Invalid appointment ID or status.");
            return;
        }
        boolean ok = AppointmentDao.updateStatusAndNotes(id.intValue(), status, notes, actor);
        if (!ok) {
            sendJsonError(res, 404, "Appointment not found.");
            return;
        }
        res.setContentType("application/json;charset=UTF-8");
        res.getWriter().write("{\"ok\":true}");
    }

    private void handleExportAppointments(HttpServletRequest req, HttpServletResponse res) throws Exception {
        String search = req.getParameter("search");
        String doctorFilter = req.getParameter("doctorFilter");
        String dateFilter = req.getParameter("dateFilter");
        String statusFilter = req.getParameter("statusFilter");

        List<AppointmentDao.Appointment> list = AppointmentDao.findFiltered(
            search, doctorFilter, dateFilter, statusFilter, 500, 0
        );
        res.setContentType("text/csv;charset=UTF-8");
        res.setHeader("Content-Disposition", "attachment; filename=\"curanova_appointments.csv\"");
        PrintWriter out = res.getWriter();
        out.println("ID,Patient Code,Patient Name,Phone,Doctor,Date,Time,Status,Reason,Clinical Notes");
        for (AppointmentDao.Appointment a : list) {
            String timeStr = a.appointmentTime == null ? "" : a.appointmentTime.toString().substring(0, 5);
            out.print(a.id); out.print(',');
            out.print(csvCell(a.patientCode)); out.print(',');
            out.print(csvCell(a.patientName)); out.print(',');
            out.print(csvCell(a.phone)); out.print(',');
            out.print(csvCell(a.doctor)); out.print(',');
            out.print(csvCell(a.appointmentDate)); out.print(',');
            out.print(csvCell(timeStr)); out.print(',');
            out.print(csvCell(a.status)); out.print(',');
            out.print(csvCell(a.reason)); out.print(',');
            out.println(csvCell(a.notes));
        }
    }

    private String csvCell(Object val) {
        if (val == null) return "\"\"";
        String s = val.toString();
        // Mitigate CSV/spreadsheet formula injection
        if (!s.isEmpty()) {
            char first = s.charAt(0);
            if (first == '=' || first == '+' || first == '-' || first == '@' || first == '\t' || first == '\r') {
                s = "'" + s;
            }
        }
        return "\"" + s.replace("\"", "\"\"") + "\"";
    }

    private void sendJsonError(HttpServletResponse res, int status, String message) throws IOException {
        res.setStatus(status);
        res.setContentType("application/json;charset=UTF-8");
        res.getWriter().write("{\"ok\":false,\"error\":\"" + WebUtil.escJson(message) + "\"}");
    }
}
