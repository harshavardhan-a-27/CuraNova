<%@ include file="auth.jsp" %>
<%@ page import="java.time.*, java.util.List, com.hospital.dao.AppointmentDao, com.hospital.util.WebUtil" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%
AppointmentDao.DashboardStats stats = new AppointmentDao.DashboardStats();
List<AppointmentDao.Appointment> todayList = null;
List<AppointmentDao.Appointment> recentList = null;
String dashboardError = "";

try {
    stats = AppointmentDao.getDashboardStats();
    todayList = AppointmentDao.findToday();
    recentList = AppointmentDao.findRecent(5);
} catch (Exception e) {
    application.log("Dashboard load error", e);
    dashboardError = "Unable to load dashboard statistics.";
}
%>
<!DOCTYPE html>
<html>
<head>
    <title>CuraNova - Dashboard</title>
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet">
    <style>
        body { margin: 0; background: #f1f7fb; color: #263746; font-family: Arial, sans-serif; }
        .hospital-header { background: #087eaa; color: white; padding: 22px 40px; }
        .hospital-header h1 { margin: 0; font-size: 28px; font-weight: bold; }
        .hospital-header p { margin: 7px 0 0; color: #e4f5fc; font-size: 14px; }
        .hospital-nav { background: white; padding: 16px 40px; border-bottom: 1px solid #dce8ee; }
        .hospital-nav a { color: #087eaa; text-decoration: none; font-weight: bold; margin-right: 22px; font-size: 14px; }
        .hospital-nav a:hover { color: #055b7d; }
        .main-container { max-width: 1400px; margin: 35px auto; padding: 0 20px; }
        .main-card { background: white; padding: 30px; border-radius: 13px; box-shadow: 0 3px 18px rgba(30,80,110,.08); }
        .section-title { color: #087eaa; font-weight: bold; }
        .subtitle { color: #758795; font-size: 14px; }
        .section-heading { font-size: 19px; font-weight: bold; margin-bottom: 18px; color: #263746; }
        .stat-card { background: white; border: 1px solid #e1eaf0; border-radius: 11px; padding: 22px; height: 100%; transition: .2s; }
        .stat-card:hover { transform: translateY(-3px); box-shadow: 0 5px 16px rgba(30,80,110,.09); }
        .stat-icon { width: 48px; height: 48px; border-radius: 10px; display: flex; align-items: center; justify-content: center; font-size: 23px; margin-bottom: 15px; }
        .icon-blue { background: #e5f3fa; color: #087eaa; }
        .icon-green { background: #e1f5eb; color: #198754; }
        .icon-orange { background: #fff1df; color: #e58b19; }
        .icon-purple { background: #f0eaff; color: #7952b3; }
        .stat-label { color: #758795; font-size: 13px; margin-bottom: 6px; }
        .stat-number { font-size: 30px; font-weight: bold; color: #263746; margin: 0; }
        .content-panel { background: white; border: 1px solid #e1eaf0; border-radius: 11px; padding: 22px; height: 100%; }
        .appointment-table { min-width: 650px; width: 100%; margin-top: 10px; }
        .appointment-table thead th { background: #087eaa; color: white; padding: 14px 12px; font-size: 13px; white-space: nowrap; }
        .appointment-table tbody td { padding: 14px 12px; border-bottom: 1px solid #e5edf2; vertical-align: middle; font-size: 13px; }
        .appointment-table tbody tr:nth-child(even) { background: #f6fafc; }
        .doctor-label { display: inline-block; background: #e9f4fa; color: #087eaa; padding: 5px 9px; border-radius: 5px; font-weight: 600; }
        .doctor-row { margin-bottom: 20px; }
        .doctor-info { display: flex; justify-content: space-between; align-items: center; font-size: 13px; margin-bottom: 8px; gap: 10px; }
        .doctor-name { font-weight: 600; color: #354b5c; }
        .doctor-count { color: #087eaa; font-weight: bold; }
        .progress { height: 10px; background: #eaf1f5; border-radius: 20px; }
        .progress-bar { background: #087eaa; border-radius: 20px; }
        .react-live-clock { display: inline-flex; align-items: center; gap: 7px; color: #087eaa; background: #e9f4fa; border: 1px solid #dcecf5; border-radius: 20px; padding: 7px 12px; font-size: 13px; font-weight: bold; margin-top: 12px; }
        .react-live-clock i { color: #198754; }
        .hospital-footer { text-align: center; padding: 25px; color: #82939e; font-size: 13px; }
        @media(max-width:650px) {
            .hospital-header { padding: 20px; }
            .hospital-header h1 { font-size: 22px; }
            .hospital-nav { padding: 15px; line-height: 2.4; }
            .hospital-nav a { display: inline-block; margin-right: 13px; }
            .main-container { margin: 20px auto; padding: 0 12px; }
            .main-card { padding: 18px; }
            .stat-number { font-size: 25px; }
        }
    </style>
    <link rel="stylesheet" href="css/theme.css">
</head>
<body>
<%@ include file="topbar.jspf" %>

<div class="hospital-header">
    <h1>CuraNova</h1>
    <p>Your Health, Our Priority</p>
</div>
<div class="hospital-nav">
    <a href="patients.jsp">Patients</a>
    <a href="bookAppointment.jsp">Book Appointment</a>
    <a href="viewAppointments.jsp">Appointments</a>
    <a href="patientHistory.jsp">Patient History</a>
</div>

<div class="main-container">
<div class="main-card">
    <div class="d-flex justify-content-between align-items-center flex-wrap gap-3 mb-4">
        <div>
            <h2 class="section-title mb-1">Welcome to Hospital Dashboard</h2>
            <p class="subtitle mb-0">Monitor patients, appointments and hospital activities.</p>
            <div id="react-clock-root"></div>
        </div>
        <a href="bookAppointment.jsp" class="btn btn-primary">
            <i class="bi bi-plus-circle me-1"></i> Book New Appointment
        </a>
    </div>

    <% if (!dashboardError.isEmpty()) { %>
        <div class="alert alert-danger">Unable to load dashboard statistics: <%= WebUtil.esc(dashboardError) %></div>
    <% } else { %>

    <h5 class="section-heading"><i class="bi bi-bar-chart-line me-2 text-primary"></i>Hospital Overview</h5>
    <div class="row g-3 mb-5">
        <div class="col-xl-3 col-md-6">
            <div class="stat-card">
                <div class="stat-icon icon-blue"><i class="bi bi-people"></i></div>
                <div class="stat-label">Total Patients</div>
                <h3 class="stat-number"><%= stats.totalPatients %></h3>
            </div>
        </div>
        <div class="col-xl-3 col-md-6">
            <div class="stat-card">
                <div class="stat-icon icon-purple"><i class="bi bi-calendar2-check"></i></div>
                <div class="stat-label">Total Appointments</div>
                <h3 class="stat-number"><%= stats.totalAppointments %></h3>
            </div>
        </div>
        <div class="col-xl-3 col-md-6">
            <div class="stat-card">
                <div class="stat-icon icon-orange"><i class="bi bi-calendar-event"></i></div>
                <div class="stat-label">Upcoming Appointments</div>
                <h3 class="stat-number"><%= stats.upcomingAppointments %></h3>
            </div>
        </div>
        <div class="col-xl-3 col-md-6">
            <div class="stat-card">
                <div class="stat-icon icon-green"><i class="bi bi-check-circle"></i></div>
                <div class="stat-label">Completed Appointments</div>
                <h3 class="stat-number"><%= stats.completedAppointments %></h3>
            </div>
        </div>
    </div>

    <div class="row g-4 mb-5">
        <div class="col-lg-7">
            <div class="content-panel">
                <div class="d-flex justify-content-between align-items-center mb-3">
                    <h5 class="section-heading mb-0"><i class="bi bi-calendar-day me-2 text-primary"></i>Today's Appointments</h5>
                    <span class="badge bg-primary-subtle text-primary"><%= LocalDate.now() %></span>
                </div>
                <div class="table-responsive">
                    <table class="table appointment-table">
                        <thead>
                            <tr><th>Patient</th><th>Doctor</th><th>Time</th></tr>
                        </thead>
                        <tbody>
                        <% if (todayList == null || todayList.isEmpty()) { %>
                            <tr>
                                <td colspan="3" class="text-center text-muted py-4">
                                    <i class="bi bi-calendar-x fs-3 d-block mb-2"></i>
                                    No appointments scheduled for today.
                                </td>
                            </tr>
                        <% } else {
                             for (AppointmentDao.Appointment a : todayList) {
                               String tVal = a.appointmentTime == null ? "Not set" : a.appointmentTime.toString().substring(0, 5);
                        %>
                            <tr>
                                <td><strong><%= WebUtil.esc(a.patientName) %></strong></td>
                                <td><span class="doctor-label"><%= WebUtil.esc(a.doctor) %></span></td>
                                <td><%= WebUtil.esc(tVal) %></td>
                            </tr>
                        <%   }
                           } %>
                        </tbody>
                    </table>
                </div>
                <a href="viewAppointments.jsp" class="btn btn-outline-primary btn-sm mt-2">
                    View All Appointments <i class="bi bi-arrow-right ms-1"></i>
                </a>
            </div>
        </div>

        <div class="col-lg-5">
            <div class="content-panel">
                <h5 class="section-heading"><i class="bi bi-person-badge me-2 text-primary"></i>Doctor-wise Appointments</h5>
                <p class="subtitle mb-4">Distribution of appointments among doctors.</p>
                <% if (stats.doctorNames.isEmpty()) { %>
                    <div class="text-center text-muted py-4">
                        <i class="bi bi-bar-chart fs-2 d-block mb-2"></i>
                        No doctor appointment data available.
                    </div>
                <% } else {
                     for (int i = 0; i < stats.doctorNames.size(); i++) {
                       int count = stats.doctorCounts.get(i).intValue();
                       int percentage = (int) Math.round((count * 100.0) / stats.maxDoctorCount);
                %>
                    <div class="doctor-row">
                        <div class="doctor-info">
                            <span class="doctor-name"><%= WebUtil.esc(stats.doctorNames.get(i)) %></span>
                            <span class="doctor-count"><%= count %> appointments</span>
                        </div>
                        <div class="progress">
                            <div class="progress-bar" role="progressbar" style="width:<%= percentage %>%;"
                                 aria-valuenow="<%= percentage %>" aria-valuemin="0" aria-valuemax="100"></div>
                        </div>
                    </div>
                <%   }
                   } %>
            </div>
        </div>
    </div>

    <div class="d-flex justify-content-between align-items-center flex-wrap gap-2 mb-3">
        <h5 class="section-heading mb-0"><i class="bi bi-clock-history me-2 text-primary"></i>Recent Appointments</h5>
        <a href="viewAppointments.jsp" class="btn btn-outline-primary btn-sm">
            View All <i class="bi bi-arrow-right ms-1"></i>
        </a>
    </div>

    <div class="table-responsive">
        <table class="table appointment-table">
            <thead>
                <tr>
                    <th>ID</th><th>Patient Name</th><th>Phone</th><th>Doctor</th><th>Date</th><th>Time</th><th>Status</th>
                </tr>
            </thead>
            <tbody>
            <% if (recentList == null || recentList.isEmpty()) { %>
                <tr>
                    <td colspan="7" class="text-center py-5 text-muted">
                        <i class="bi bi-calendar-x fs-2 d-block mb-2"></i>
                        No appointments available.
                    </td>
                </tr>
            <% } else {
                 for (AppointmentDao.Appointment a : recentList) {
                   String dVal = a.appointmentDate == null ? "Not recorded" : a.appointmentDate.toString();
                   String tVal = a.appointmentTime == null ? "-" : a.appointmentTime.toString().substring(0, 5);
                   String st = (a.status == null || a.status.isEmpty()) ? "Upcoming" : ("Scheduled".equalsIgnoreCase(a.status) ? "Upcoming" : a.status);
                   boolean isComp = "Completed".equalsIgnoreCase(st);
                   String stClass = isComp ? "bg-success-subtle text-success"
                       : ("Cancelled".equalsIgnoreCase(st) ? "bg-danger-subtle text-danger" : "bg-primary-subtle text-primary");
            %>
                <tr>
                    <td><strong>#<%= a.id %></strong></td>
                    <td><strong><%= WebUtil.esc(a.patientName) %></strong></td>
                    <td><%= WebUtil.esc(a.phone) %></td>
                    <td><span class="doctor-label"><%= WebUtil.esc(a.doctor) %></span></td>
                    <td><%= WebUtil.esc(dVal) %></td>
                    <td><%= WebUtil.esc(tVal) %></td>
                    <td><span class="badge rounded-pill <%= stClass %> px-3 py-2"><%= WebUtil.esc(st) %></span></td>
                </tr>
            <%   }
               } %>
            </tbody>
        </table>
    </div>
    <% } %>
</div>
</div>

<div class="hospital-footer">CuraNova Hospital Management &copy; 2026 | Patient Care Portal</div>
<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
<script src="https://unpkg.com/react@18/umd/react.development.js"></script>
<script src="https://unpkg.com/react-dom@18/umd/react-dom.development.js"></script>
<script>
    const LiveClock = () => {
        const [currentTime, setCurrentTime] = React.useState(new Date());
        React.useEffect(() => {
            const timer = setInterval(() => setCurrentTime(new Date()), 1000);
            return () => clearInterval(timer);
        }, []);
        const formattedTime = currentTime.toLocaleTimeString("en-IN", {
            hour: "2-digit", minute: "2-digit", second: "2-digit", hour12: true
        });
        return React.createElement("div", { className: "react-live-clock" },
            React.createElement("i", { className: "bi bi-clock-fill" }),
            React.createElement("span", null, "Live Dashboard Time: " + formattedTime)
        );
    };
    const rootElement = document.getElementById("react-clock-root");
    if (rootElement) {
        ReactDOM.createRoot(rootElement).render(React.createElement(LiveClock));
    }
</script>
</body>
</html>
