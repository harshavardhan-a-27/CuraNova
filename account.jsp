<%@ include file="auth.jsp" %>
<%@ page import="java.sql.*, java.util.List, com.hospital.DBConnection, com.hospital.dao.AuditDao, com.hospital.util.PasswordUtil, com.hospital.util.WebUtil" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%
String ok = "", err = "";
String me = (String) session.getAttribute("adminUser");
String myRole = (String) session.getAttribute("adminRole");
String csrf = WebUtil.getCsrfToken(request);

if ("POST".equalsIgnoreCase(request.getMethod())) {
    request.setCharacterEncoding("UTF-8");
    String formType = WebUtil.trimToEmpty(request.getParameter("formType"));
    if ("createStaff".equals(formType)) {
        String newUser = WebUtil.trimToEmpty(request.getParameter("newUsername"));
        String fullName = WebUtil.trimToEmpty(request.getParameter("fullName"));
        String role = "STAFF".equalsIgnoreCase(request.getParameter("role")) ? "STAFF" : "ADMIN";
        String staffPass = request.getParameter("staffPassword");
        if (newUser.length() < 3 || fullName.isEmpty() || staffPass == null || staffPass.length() < 6) {
            err = "Staff username (3+ chars), full name, and password (6+ chars) are required.";
        } else {
            try (Connection con = DBConnection.getConnection();
                 PreparedStatement ps = con.prepareStatement(
                     "INSERT INTO admins (username, password_hash, full_name, role) VALUES (?, ?, ?, ?)")) {
                ps.setString(1, newUser);
                ps.setString(2, PasswordUtil.hash(staffPass));
                ps.setString(3, fullName);
                ps.setString(4, role);
                ps.executeUpdate();
                AuditDao.log(me, "CREATE", "ADMIN", newUser, "Created " + role + " account for " + fullName);
                ok = "Staff account '" + newUser + "' created successfully.";
            } catch (SQLIntegrityConstraintViolationException dup) {
                err = "Username already exists.";
            } catch (Exception e) {
                application.log("Create staff error", e);
                err = "Unable to create staff account.";
            }
        }
    } else {
        String cur = request.getParameter("current"), np = request.getParameter("newpass"), cf = request.getParameter("confirm");
        if (cur == null || np == null || cf == null || np.length() < 6) err = "New password must be at least 6 characters.";
        else if (!np.equals(cf)) err = "New passwords do not match.";
        else try (Connection con = DBConnection.getConnection();
                  PreparedStatement sel = con.prepareStatement("SELECT admin_id, password_hash FROM admins WHERE username=?")) {
            sel.setString(1, me);
            try (ResultSet rs = sel.executeQuery()) {
                if (rs.next() && PasswordUtil.verify(cur, rs.getString("password_hash"))) {
                    try (PreparedStatement upd = con.prepareStatement("UPDATE admins SET password_hash=? WHERE admin_id=?")) {
                        upd.setString(1, PasswordUtil.hash(np));
                        upd.setInt(2, rs.getInt("admin_id"));
                        upd.executeUpdate();
                        AuditDao.log(me, "PASSWORD_CHANGE", "ADMIN", me, "Updated account password");
                        ok = "Password updated successfully.";
                    }
                } else {
                    err = "Current password is incorrect.";
                }
            }
        } catch (Exception e) {
            application.log("Password update error", e);
            err = "Unable to update password.";
        }
    }
}

List<AuditDao.AuditEntry> recentLogs = AuditDao.findRecent(15);
%>
<!DOCTYPE html>
<html lang="en"><head>
<meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="csrf-token" content="<%= WebUtil.esc(csrf) %>">
<title>My Account - CuraNova</title>
<link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
<link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet">
<link rel="stylesheet" href="css/theme.css">
</head><body>
<%@ include file="topbar.jspf" %>
<div class="cn-page">
  <h2 class="cn-title"><i class="bi bi-shield-lock"></i> System Administrator &amp; Account</h2>
  <p class="text-muted">Signed in as <b><%= WebUtil.esc(me) %></b>
    <span class="badge bg-primary-subtle text-primary ms-1"><%= WebUtil.esc(myRole == null ? "ADMIN" : myRole) %></span>
  </p>
  <% if (!ok.isEmpty()) { %><div class="alert alert-success"><%= WebUtil.esc(ok) %></div><% } %>
  <% if (!err.isEmpty()) { %><div class="alert alert-danger"><%= WebUtil.esc(err) %></div><% } %>

  <div class="row g-4 mb-4">
    <div class="col-lg-6">
      <form method="post" class="cn-card h-100">
        <input type="hidden" name="_csrf" value="<%= WebUtil.esc(csrf) %>">
        <input type="hidden" name="formType" value="changePassword">
        <h5 class="mb-3"><i class="bi bi-key me-1"></i> Change Password</h5>
        <label class="form-label">Current password</label><input type="password" name="current" class="form-control mb-3" required>
        <label class="form-label">New password</label><input type="password" name="newpass" class="form-control mb-3" required minlength="6">
        <label class="form-label">Confirm new password</label><input type="password" name="confirm" class="form-control mb-3" required>
        <button class="btn btn-primary">Update Password</button>
      </form>
    </div>

    <div class="col-lg-6">
      <form method="post" class="cn-card h-100">
        <input type="hidden" name="_csrf" value="<%= WebUtil.esc(csrf) %>">
        <input type="hidden" name="formType" value="createStaff">
        <h5 class="mb-3"><i class="bi bi-person-plus me-1"></i> Add Staff / Admin Account</h5>
        <div class="row g-3">
          <div class="col-md-6">
            <label class="form-label">Username</label>
            <input type="text" name="newUsername" class="form-control" required minlength="3">
          </div>
          <div class="col-md-6">
            <label class="form-label">Role</label>
            <select name="role" class="form-select">
              <option value="STAFF">Staff / Receptionist</option>
              <option value="ADMIN">Administrator</option>
            </select>
          </div>
          <div class="col-12">
            <label class="form-label">Full Name</label>
            <input type="text" name="fullName" class="form-control" required>
          </div>
          <div class="col-12">
            <label class="form-label">Password</label>
            <input type="password" name="staffPassword" class="form-control" required minlength="6">
          </div>
        </div>
        <button class="btn btn-primary mt-3">Create Account</button>
      </form>
    </div>
  </div>

  <div class="cn-card">
    <h5 class="mb-3"><i class="bi bi-journal-text me-1"></i> Recent System Audit Log</h5>
    <div class="table-responsive">
      <table class="table table-hover mb-0">
        <thead>
          <tr>
            <th>Time</th>
            <th>User</th>
            <th>Action</th>
            <th>Entity</th>
            <th>Details</th>
          </tr>
        </thead>
        <tbody>
        <% if (recentLogs.isEmpty()) { %>
          <tr><td colspan="5" class="text-center text-muted py-3">No audit entries recorded yet.</td></tr>
        <% } else {
             for (AuditDao.AuditEntry entry : recentLogs) { %>
          <tr>
            <td class="text-muted small"><%= WebUtil.esc(entry.createdAt) %></td>
            <td><strong><%= WebUtil.esc(entry.username) %></strong></td>
            <td><span class="badge bg-light text-dark border"><%= WebUtil.esc(entry.action) %></span></td>
            <td><%= WebUtil.esc(entry.entityType) %> <%= entry.entityId != null ? "#" + WebUtil.esc(entry.entityId) : "" %></td>
            <td><%= WebUtil.esc(entry.details) %></td>
          </tr>
        <%   }
           } %>
        </tbody>
      </table>
    </div>
  </div>
</div>
<div class="cn-footer">CuraNova Hospital Management &copy; 2026</div>
<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
</body></html>
