<%@ include file="auth.jsp" %>
<%@ page import="java.time.*, com.hospital.dao.AppointmentDao, com.hospital.util.WebUtil" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%
String code = WebUtil.trimToEmpty(request.getParameter("patient_code"));
String doctor = WebUtil.trimToEmpty(request.getParameter("doctor"));
String dateStr = WebUtil.trimToEmpty(request.getParameter("date"));
String timeStr = WebUtil.trimToEmpty(request.getParameter("time"));
String reason = WebUtil.trimToEmpty(request.getParameter("reason"));
String actor = (String) session.getAttribute("adminUser");

if (code.isEmpty() || doctor.isEmpty() || dateStr.isEmpty() || timeStr.isEmpty() || reason.isEmpty()) {
    WebUtil.setFlashError(session, "Please fill in all appointment details.");
    response.sendRedirect("bookAppointment.jsp" + (code.isEmpty() ? "" : "?code=" + WebUtil.urlEncode(code)));
    return;
}

LocalDate appointmentDate;
LocalTime appointmentTime;
try {
    appointmentDate = LocalDate.parse(dateStr);
    appointmentTime = LocalTime.parse(timeStr);
} catch (Exception e) {
    WebUtil.setFlashError(session, "Invalid appointment date or time format.");
    response.sendRedirect("bookAppointment.jsp?error=invalidDate");
    return;
}

if (appointmentDate.isBefore(LocalDate.now()) ||
    (appointmentDate.equals(LocalDate.now()) && !appointmentTime.isAfter(LocalTime.now()))) {
    WebUtil.setFlashError(session, "Please select a valid future appointment date and time.");
    response.sendRedirect("bookAppointment.jsp?error=invalidDate");
    return;
}

try {
    String result = AppointmentDao.book(code, doctor, appointmentDate, appointmentTime, reason, actor);
    if ("OK".equals(result)) {
        WebUtil.setFlashSuccess(session, "Appointment booked successfully for " + code + " with " + doctor + ".");
        response.sendRedirect("viewAppointments.jsp");
        return;
    }
    String errMsg = "Unable to book appointment.";
    if ("PATIENT_NOT_FOUND".equals(result)) {
        errMsg = "Patient code '" + code + "' was not found. Please register the patient first.";
    } else if ("DOCTOR_UNAVAILABLE".equals(result)) {
        errMsg = "Selected doctor is currently not available.";
    } else if ("HOURS_NOT_CONFIGURED".equals(result)) {
        errMsg = "Doctor's working hours are not configured.";
    } else if ("OUTSIDE_HOURS".equals(result)) {
        errMsg = "Selected time is outside the doctor's working hours.";
    } else if ("SLOT_TAKEN".equals(result)) {
        errMsg = "This doctor already has an appointment at that date and time.";
    }
    WebUtil.setFlashError(session, errMsg);
} catch (Exception e) {
    application.log("Appointment booking error", e);
    WebUtil.setFlashError(session, "Booking failed due to a system error. Please try again.");
}

response.sendRedirect("bookAppointment.jsp" + (code.isEmpty() ? "" : "?code=" + WebUtil.urlEncode(code)));
%>
