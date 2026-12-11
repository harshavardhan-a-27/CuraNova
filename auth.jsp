<%-- CuraNova: admin session guard (fallback alongside AppSecurityFilter). --%>
<%
if (session.getAttribute("adminUser") == null) {
    response.sendRedirect(request.getContextPath() + "/login.jsp");
    return;
}
%>
