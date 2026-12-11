<%@ include file="auth.jsp" %>
<%@ page import="com.hospital.dao.PatientDao, com.hospital.util.WebUtil" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%
if (!"POST".equalsIgnoreCase(request.getMethod())) {
    WebUtil.setFlashError(session, "Invalid delete request method.");
    response.sendRedirect("patients.jsp");
    return;
}

Integer pid = WebUtil.parseIntOrNull(request.getParameter("id"));
String actor = (String) session.getAttribute("adminUser");

if (pid == null) {
    WebUtil.setFlashError(session, "Invalid patient ID.");
    response.sendRedirect("patients.jsp");
    return;
}

try {
    String result = PatientDao.deleteIfNoAppointments(pid.intValue(), actor);
    if ("OK".equals(result)) {
        WebUtil.setFlashSuccess(session, "Patient record deleted successfully.");
    } else if ("HAS_APPOINTMENTS".equals(result)) {
        WebUtil.setFlashError(session, "Cannot delete this patient because appointment history exists.");
    } else {
        WebUtil.setFlashError(session, "Patient record not found.");
    }
} catch (Exception e) {
    application.log("Delete patient error", e);
    WebUtil.setFlashError(session, "Unable to delete patient record.");
}

response.sendRedirect("patients.jsp");
%>
