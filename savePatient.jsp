<%@ include file="auth.jsp" %>
<%@ page import="java.sql.Date, com.hospital.dao.PatientDao, com.hospital.util.WebUtil" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%
String id = WebUtil.trimToEmpty(request.getParameter("patient_id"));
String name = WebUtil.trimToEmpty(request.getParameter("name"));
String dobStr = WebUtil.trimToEmpty(request.getParameter("dob"));
String gender = WebUtil.trimToEmpty(request.getParameter("gender"));
String phone = WebUtil.trimToEmpty(request.getParameter("phone"));
String address = WebUtil.trimToEmpty(request.getParameter("address"));
String actor = (String) session.getAttribute("adminUser");

if (name.isEmpty() || !phone.matches("[0-9]{10}") || gender.isEmpty()) {
    WebUtil.setFlashError(session, "Please enter a valid patient name, gender, and 10-digit phone number.");
    response.sendRedirect(id.isEmpty() ? "patients.jsp" : "patients.jsp?edit=" + WebUtil.urlEncode(id));
    return;
}

Date dob = null;
if (!dobStr.isEmpty()) {
    try {
        dob = Date.valueOf(dobStr);
    } catch (Exception e) {
        WebUtil.setFlashError(session, "Invalid date of birth format.");
        response.sendRedirect(id.isEmpty() ? "patients.jsp" : "patients.jsp?edit=" + WebUtil.urlEncode(id));
        return;
    }
}

try {
    if (id.isEmpty()) {
        String code = PatientDao.create(name, dob, gender, phone, address, actor);
        WebUtil.setFlashSuccess(session, "Patient registered successfully with ID " + code + ".");
    } else {
        Integer pid = WebUtil.parseIntOrNull(id);
        if (pid == null) {
            WebUtil.setFlashError(session, "Invalid patient ID.");
        } else if (PatientDao.update(pid.intValue(), name, dob, gender, phone, address, actor)) {
            WebUtil.setFlashSuccess(session, "Patient details updated successfully.");
        } else {
            WebUtil.setFlashError(session, "Patient record not found.");
        }
    }
} catch (Exception e) {
    application.log("Save patient error", e);
    WebUtil.setFlashError(session, "Unable to save patient details. Please verify the inputs and try again.");
}

response.sendRedirect("patients.jsp");
%>
