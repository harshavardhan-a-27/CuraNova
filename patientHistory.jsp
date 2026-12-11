<%@ include file="auth.jsp" %>
<%@ page import="java.time.*, java.util.List, com.hospital.dao.AppointmentDao, com.hospital.dao.PatientDao, com.hospital.util.WebUtil" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%
String code = WebUtil.trimToEmpty(request.getParameter("code"));
PatientDao.Patient patient = null;
List<AppointmentDao.Appointment> historyList = null;
String errorMessage = "";

if (!code.isEmpty()) {
    try {
        patient = PatientDao.findByCode(code);
        if (patient != null) {
            historyList = AppointmentDao.findByPatientId(patient.patientId);
        }
    } catch (Exception e) {
        application.log("Patient history lookup error", e);
        errorMessage = "Unable to load patient information.";
    }
}
%>
<!DOCTYPE html>
<html>
<head>
    <title>Patient History - CuraNova</title>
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
        .main-container { max-width: 1250px; margin: 35px auto; padding: 0 20px; }
        .main-card { background: white; padding: 30px; border-radius: 13px; box-shadow: 0 3px 18px rgba(30,80,110,.08); }
        .section-title { color: #087eaa; font-weight: bold; }
        .subtitle { color: #758795; font-size: 14px; }
        .search-box { background: #f7fafc; border: 1px solid #e1eaf0; border-radius: 10px; padding: 22px; }
        .form-label { font-weight: 600; font-size: 14px; }
        .form-control { padding: 12px; border-radius: 7px; }
        .patient-card { background: #f8fbfd; border: 1px solid #e1eaf0; border-radius: 10px; padding: 20px; height: 100%; }
        .patient-card .icon-box { width: 43px; height: 43px; display: flex; align-items: center; justify-content: center; background: #e5f3fa; color: #087eaa; border-radius: 9px; font-size: 20px; margin-bottom: 12px; }
        .patient-card .label { color: #7a8b98; font-size: 12px; margin-bottom: 5px; }
        .patient-card .value { font-size: 15px; font-weight: bold; color: #263746; word-break: break-word; }
        .patient-code { display: inline-block; background: #e5f3fa; color: #087eaa; padding: 6px 12px; border-radius: 6px; font-weight: bold; font-size: 13px; }
        .history-table { min-width: 750px; width: 100%; margin-top: 15px; }
        .history-table thead th { background: #087eaa; color: white; padding: 15px 12px; font-size: 13px; white-space: nowrap; }
        .history-table tbody td { padding: 15px 12px; border-bottom: 1px solid #e5edf2; vertical-align: middle; font-size: 13px; }
        .history-table tbody tr:nth-child(even) { background: #f6fafc; }
        .history-table tbody tr:hover { background: #eaf5fa; }
        .doctor-label { display: inline-block; background: #e9f4fa; color: #087eaa; padding: 5px 9px; border-radius: 5px; font-weight: 600; }
        .empty-box { text-align: center; padding: 45px 15px; color: #758795; }
        .empty-box i { font-size: 42px; display: block; margin-bottom: 12px; }
        .hospital-footer { text-align: center; padding: 25px; color: #82939e; font-size: 13px; }
        .react-filter-box { background: #f7fafc; border: 1px solid #e1eaf0; border-radius: 9px; padding: 16px; margin-bottom: 15px; }
        .react-filter-box label { font-size: 13px; font-weight: 600; margin-bottom: 6px; }
        .react-filter-box input, .react-filter-box select { width: 100%; padding: 9px; border: 1px solid #cedce5; border-radius: 6px; background: white; }
        .react-filter-status { font-size: 13px; color: #087eaa; margin-top: 10px; }
        @media(max-width:650px) {
            .hospital-header { padding: 20px; }
            .hospital-header h1 { font-size: 22px; }
            .hospital-nav { padding: 15px; line-height: 2.4; }
            .main-container { margin: 20px auto; padding: 0 12px; }
            .main-card { padding: 18px; }
        }
    </style>
    <link rel="stylesheet" href="css/theme.css">
</head>
<body>
<%@ include file="topbar.jspf" %>

<div class="hospital-header">
    <h1>CuraNova</h1>
    <p>Patient Medical Visit History</p>
</div>
<div class="hospital-nav">
    <a href="index.jsp">Home</a>
    <a href="patients.jsp">Patients</a>
    <a href="bookAppointment.jsp">Book Appointment</a>
    <a href="viewAppointments.jsp">Appointments</a>
</div>

<div class="main-container">
<div class="main-card">
    <div class="mb-4">
        <h2 class="section-title mb-1"><i class="bi bi-clock-history me-2"></i> Patient History</h2>
        <p class="subtitle mb-0">View patient information and previous medical appointments.</p>
    </div>

    <div class="search-box mb-4">
        <h6 class="fw-bold mb-3"><i class="bi bi-search me-2"></i> Search Patient</h6>
        <form method="get" action="patientHistory.jsp">
            <div class="row g-3 align-items-end">
                <div class="col-md-9">
                    <label class="form-label">Enter Patient ID</label>
                    <input type="text" name="code" class="form-control" placeholder="Example: PAT1794990137079"
                           value="<%= WebUtil.esc(code) %>" required>
                </div>
                <div class="col-md-3">
                    <button type="submit" class="btn btn-primary w-100"><i class="bi bi-search me-1"></i> Search Patient</button>
                </div>
            </div>
        </form>
    </div>

    <% if (!errorMessage.isEmpty()) { %>
        <div class="alert alert-danger"><i class="bi bi-exclamation-triangle me-2"></i> <%= WebUtil.esc(errorMessage) %></div>
    <% } %>

    <% if (!code.isEmpty() && errorMessage.isEmpty() && patient == null) { %>
        <div class="alert alert-warning d-flex align-items-center">
            <i class="bi bi-person-x fs-4 me-3"></i>
            <div><strong>Patient not found.</strong> Please check the Patient ID and try again.</div>
        </div>
    <% } %>

    <% if (patient != null) { %>
        <div class="d-flex justify-content-between align-items-center flex-wrap gap-2 mb-3">
            <div>
                <h5 class="fw-bold mb-1"><i class="bi bi-person-vcard me-2 text-primary"></i> Patient Information</h5>
                <span class="patient-code"><%= WebUtil.esc(patient.patientCode) %></span>
            </div>
            <a href="patients.jsp" class="btn btn-outline-primary btn-sm"><i class="bi bi-people me-1"></i> Back to Patients</a>
        </div>

        <div class="row g-3 mb-4">
            <div class="col-lg-3 col-md-6">
                <div class="patient-card">
                    <div class="icon-box"><i class="bi bi-person"></i></div>
                    <div class="label">Patient Name</div>
                    <div class="value"><%= WebUtil.esc(patient.patientName) %></div>
                </div>
            </div>
            <div class="col-lg-3 col-md-6">
                <div class="patient-card">
                    <div class="icon-box"><i class="bi bi-gender-ambiguous"></i></div>
                    <div class="label">Gender</div>
                    <div class="value"><%= (patient.gender == null || patient.gender.trim().isEmpty()) ? "Not recorded" : WebUtil.esc(patient.gender) %></div>
                </div>
            </div>
            <div class="col-lg-3 col-md-6">
                <div class="patient-card">
                    <div class="icon-box"><i class="bi bi-telephone"></i></div>
                    <div class="label">Phone Number</div>
                    <div class="value"><%= (patient.phone == null || patient.phone.trim().isEmpty()) ? "Not recorded" : WebUtil.esc(patient.phone) %></div>
                </div>
            </div>
            <div class="col-lg-3 col-md-6">
                <div class="patient-card">
                    <div class="icon-box"><i class="bi bi-calendar-event"></i></div>
                    <div class="label">Date of Birth</div>
                    <div class="value"><%= patient.dob == null ? "Not recorded" : WebUtil.esc(patient.dob.toString()) %></div>
                </div>
            </div>
        </div>

        <div class="d-flex justify-content-between align-items-center flex-wrap gap-2 mb-3">
            <h5 class="fw-bold mb-0"><i class="bi bi-calendar2-check me-2 text-primary"></i> Previous Appointments</h5>
            <span class="text-muted small">Medical visit records</span>
        </div>

        <div id="reactHistoryFilter"></div>

        <div class="table-responsive">
            <table class="table history-table" id="historyTable">
                <thead>
                    <tr><th>#</th><th>Doctor</th><th>Appointment Date</th><th>Time</th><th>Reason</th><th>Status</th></tr>
                </thead>
                <tbody>
                <% if (historyList == null || historyList.isEmpty()) { %>
                    <tr>
                        <td colspan="6">
                            <div class="empty-box">
                                <i class="bi bi-calendar-x"></i>
                                <strong>No previous appointments.</strong>
                                <p class="mb-0 mt-2">No appointment records are available for this patient.</p>
                            </div>
                        </td>
                    </tr>
                <% } else {
                     int rowNumber = 0;
                     for (AppointmentDao.Appointment a : historyList) {
                       rowNumber++;
                       String dVal = a.appointmentDate == null ? "Not recorded" : a.appointmentDate.toString();
                       String tVal = a.appointmentTime == null ? "Not recorded" : a.appointmentTime.toString().substring(0, 5);
                       LocalDateTime dt = null;
                       if (a.appointmentDate != null) {
                           dt = a.appointmentTime == null
                               ? a.appointmentDate.toLocalDate().atStartOfDay()
                               : LocalDateTime.of(a.appointmentDate.toLocalDate(), a.appointmentTime.toLocalTime());
                       }
                       boolean completed = "Completed".equalsIgnoreCase(a.status) ||
                           (dt != null && dt.isBefore(LocalDateTime.now()) && !"Cancelled".equalsIgnoreCase(a.status));
                       String hStatus = completed ? "Completed" : "Upcoming";
                       String hClass = completed ? "bg-success-subtle text-success" : "bg-primary-subtle text-primary";
                %>
                    <tr class="history-row"
                        data-doctor="<%= WebUtil.esc(a.doctor) %>"
                        data-date="<%= WebUtil.esc(dVal) %>"
                        data-reason="<%= WebUtil.esc(a.reason) %>"
                        data-status="<%= hStatus %>">
                        <td><strong><%= rowNumber %></strong></td>
                        <td><span class="doctor-label"><%= WebUtil.esc(a.doctor) %></span></td>
                        <td><%= WebUtil.esc(dVal) %></td>
                        <td><%= WebUtil.esc(tVal) %></td>
                        <td><%= (a.reason == null || a.reason.trim().isEmpty()) ? "-" : WebUtil.esc(a.reason) %></td>
                        <td><span class="badge rounded-pill <%= hClass %> px-3 py-2"><%= hStatus %></span></td>
                    </tr>
                <%   }
                   } %>
                </tbody>
            </table>
        </div>
    <% } %>
</div>
</div>

<div class="hospital-footer">CuraNova Hospital Management &copy; 2026</div>
<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
<script src="https://unpkg.com/react@18/umd/react.development.js"></script>
<script src="https://unpkg.com/react-dom@18/umd/react-dom.development.js"></script>
<script>
const historyRoot = document.getElementById("reactHistoryFilter");
if (historyRoot) {
    const e = React.createElement;
    function HistoryFilter() {
        const [search, setSearch] = React.useState("");
        const [status, setStatus] = React.useState("All");
        const [doctor, setDoctor] = React.useState("All");
        const rows = Array.from(document.querySelectorAll("#historyTable tbody tr.history-row"));
        const doctors = [...new Set(rows.map(row => row.dataset.doctor))].filter(Boolean);
        const filteredRows = rows.filter(row => {
            const text = (row.dataset.doctor + " " + row.dataset.date + " " + row.dataset.reason).toLowerCase();
            return text.includes(search.toLowerCase()) &&
                (status === "All" || row.dataset.status === status) &&
                (doctor === "All" || row.dataset.doctor === doctor);
        });
        React.useEffect(() => {
            rows.forEach(row => { row.style.display = filteredRows.includes(row) ? "" : "none"; });
        }, [search, status, doctor]);
        return e("div", { className: "react-filter-box" },
            e("div", { className: "row g-3 align-items-end" },
                e("div", { className: "col-md-6" },
                    e("label", null, "React Search"),
                    e("input", { type: "text", placeholder: "Search doctor, date or reason...", value: search, onChange: ev => setSearch(ev.target.value) })
                ),
                e("div", { className: "col-md-3" },
                    e("label", null, "Filter by Doctor"),
                    e("select", { value: doctor, onChange: ev => setDoctor(ev.target.value) },
                        e("option", { value: "All" }, "All Doctors"),
                        doctors.map(name => e("option", { key: name, value: name }, name))
                    )
                ),
                e("div", { className: "col-md-3" },
                    e("label", null, "Filter by Status"),
                    e("select", { value: status, onChange: ev => setStatus(ev.target.value) },
                        e("option", { value: "All" }, "All Status"),
                        e("option", { value: "Completed" }, "Completed"),
                        e("option", { value: "Upcoming" }, "Upcoming")
                    )
                )
            ),
            e("div", { className: "d-flex justify-content-between align-items-center mt-3" },
                e("span", { className: "react-filter-status" }, "Showing " + filteredRows.length + " of " + rows.length + " appointments"),
                e("button", { type: "button", className: "btn btn-outline-secondary btn-sm", onClick: () => { setSearch(""); setStatus("All"); setDoctor("All"); } }, "Clear Filters")
            )
        );
    }
    ReactDOM.createRoot(historyRoot).render(e(HistoryFilter));
}
</script>
</body>
</html>
