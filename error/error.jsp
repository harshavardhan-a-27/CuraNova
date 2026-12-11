<%@ page isErrorPage="true" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%
Integer codeObj = (Integer) request.getAttribute("javax.servlet.error.status_code");
int code = codeObj != null ? codeObj.intValue() : 500;
String title = "Something went wrong";
String detail = "An unexpected error occurred while processing your request. Please try again.";
if (code == 404) {
    title = "Page Not Found";
    detail = "The requested page or resource could not be found.";
} else if (code == 403) {
    title = "Security Check Failed";
    detail = "Your form session expired or the security token was invalid. Please refresh and try again.";
}
String ctx = request.getContextPath();
%>
<!DOCTYPE html>
<html lang="en">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title><%= code %> - CuraNova</title>
<link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
<link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet">
<link rel="stylesheet" href="<%= ctx %>/css/theme.css">
</head>
<body class="login-body">
<div class="login-card" style="max-width:460px;">
  <div class="login-brand" style="background:linear-gradient(135deg,#dc3545,#b02a37);">
    <i class="bi bi-exclamation-octagon-fill"></i>
  </div>
  <h1 style="font-size:2.2rem;"><%= code %></h1>
  <p class="fw-semibold text-dark mt-2 mb-1"><%= title %></p>
  <p class="login-sub mb-4"><%= detail %></p>
  <div class="d-flex justify-content-center gap-2">
    <a href="<%= ctx %>/index.jsp" class="btn btn-primary"><i class="bi bi-house-door me-1"></i> Dashboard</a>
    <a href="javascript:history.back()" class="btn btn-outline-secondary">Go Back</a>
  </div>
</div>
</body>
</html>
