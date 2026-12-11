<%@ page import="java.sql.*, com.hospital.DBConnection, com.hospital.dao.AuditDao, com.hospital.util.PasswordUtil, com.hospital.util.WebUtil" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%
if (session.getAttribute("adminUser") != null) { response.sendRedirect("index.jsp"); return; }

String error = "";
String msg = request.getParameter("msg");
String csrf = WebUtil.getCsrfToken(request);

if ("POST".equalsIgnoreCase(request.getMethod())) {
    request.setCharacterEncoding("UTF-8");
    String u = request.getParameter("username");
    String p = request.getParameter("password");
    if (u == null || p == null || u.trim().isEmpty() || p.isEmpty()) {
        error = "Enter both username and password.";
    } else {
        try (Connection con = DBConnection.getConnection();
             PreparedStatement ps = con.prepareStatement(
                "SELECT admin_id, username, password_hash, full_name, role FROM admins WHERE username=?")) {
            ps.setString(1, u.trim());
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    int adminId = rs.getInt("admin_id");
                    String storedHash = rs.getString("password_hash");
                    if (PasswordUtil.verify(p, storedHash)) {
                        if (PasswordUtil.needsUpgrade(storedHash)) {
                            try (PreparedStatement up = con.prepareStatement(
                                    "UPDATE admins SET password_hash=? WHERE admin_id=?")) {
                                up.setString(1, PasswordUtil.hash(p));
                                up.setInt(2, adminId);
                                up.executeUpdate();
                            }
                        }
                        try {
                            request.changeSessionId();
                        } catch (IllegalStateException ignored) {
                        }
                        session.setAttribute("adminUser", rs.getString("username"));
                        session.setAttribute("adminName", rs.getString("full_name"));
                        session.setAttribute("adminId", Integer.valueOf(adminId));
                        session.setAttribute("adminRole", rs.getString("role"));
                        WebUtil.ensureCsrfToken(session);
                        AuditDao.log(u.trim(), "LOGIN", "ADMIN", String.valueOf(adminId), "Signed in");
                        response.sendRedirect("index.jsp");
                        return;
                    }
                }
                error = "Invalid username or password.";
            }
        } catch (Exception e) {
            application.log("Login failed", e);
            error = "Login failed. Please try again.";
        }
    }
}
%>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>CuraNova - Admin Sign In</title>
<link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
<link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet">
<link rel="stylesheet" href="css/theme.css">
</head>
<body class="login-body">
<div class="login-card">
  <div class="login-brand"><i class="bi bi-heart-pulse-fill"></i></div>
  <h1>CuraNova</h1>
  <p class="login-sub">Hospital Administration Portal</p>
  <% if (!error.isEmpty()) { %><div class="alert alert-danger py-2"><i class="bi bi-exclamation-triangle"></i> <%= WebUtil.esc(error) %></div><% } %>
  <% if ("out".equals(msg)) { %><div class="alert alert-success py-2">You have been signed out.</div><% } %>
  <form method="post" autocomplete="off">
    <input type="hidden" name="_csrf" value="<%= WebUtil.esc(csrf) %>">
    <label class="form-label">Username</label>
    <div class="input-group mb-3"><span class="input-group-text"><i class="bi bi-person"></i></span>
      <input type="text" name="username" class="form-control" required autofocus></div>
    <label class="form-label">Password</label>
    <div class="input-group mb-4"><span class="input-group-text"><i class="bi bi-lock"></i></span>
      <input type="password" name="password" class="form-control" required></div>
    <button class="btn btn-primary w-100 py-2" type="submit">Sign In</button>
  </form>
  <p class="login-foot">Authorised hospital staff only</p>
</div>
</body>
</html>
