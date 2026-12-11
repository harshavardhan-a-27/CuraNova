<%@ page import="com.hospital.dao.AuditDao" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%
HttpSession existingSession = request.getSession(false);
if (existingSession != null) {
    Object u = existingSession.getAttribute("adminUser");
    if (u != null) {
        AuditDao.log(u.toString(), "LOGOUT", "ADMIN", u.toString(), "Signed out");
    }
    existingSession.invalidate();
}
response.sendRedirect("login.jsp?msg=out");
%>
