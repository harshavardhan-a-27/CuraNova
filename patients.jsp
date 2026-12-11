<%@ include file="auth.jsp" %>
<%@ page import="java.util.List, com.hospital.dao.PatientDao, com.hospital.util.WebUtil" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%
String search = request.getParameter("search");

if ("1".equals(request.getParameter("ajax"))) {
    response.setContentType("text/html;charset=UTF-8");
    try {
        List<PatientDao.Patient> list = PatientDao.search(search, 200, 0);
        if (list.isEmpty()) {
%>
<tr>
    <td colspan="5" class="text-center py-4 text-muted">
        <i class="bi bi-search fs-3 d-block mb-2"></i>
        No matching patients found.
    </td>
</tr>
<%
        } else {
            for (PatientDao.Patient p : list) {
                String encodedCode = WebUtil.urlEncode(p.patientCode);
%>
<tr>
    <td><%= WebUtil.esc(p.patientCode) %></td>
    <td><%= WebUtil.esc(p.patientName) %></td>
    <td><%= WebUtil.esc(p.gender) %></td>
    <td><%= WebUtil.esc(p.phone) %></td>
    <td>
        <div class="d-flex flex-wrap gap-2">
            <a href="patients.jsp?edit=<%= p.patientId %>" class="btn btn-sm btn-outline-primary">
                <i class="bi bi-pencil"></i> Edit
            </a>
            <a href="patientHistory.jsp?code=<%= encodedCode %>" class="btn btn-sm btn-outline-success">
                <i class="bi bi-clock-history"></i> History
            </a>
            <button type="button"
                    class="btn btn-sm btn-outline-danger delete-patient-btn"
                    data-patient-id="<%= p.patientId %>"
                    data-patient-name="<%= WebUtil.esc(p.patientName) %>">
                <i class="bi bi-trash"></i> Delete
            </button>
        </div>
    </td>
</tr>
<%
            }
        }
    } catch (Exception e) {
        application.log("Patient search error", e);
%>
<tr>
    <td colspan="5" class="text-danger text-center py-3">Unable to load patient records.</td>
</tr>
<%
    }
    return;
}

String csrf = WebUtil.getCsrfToken(request);
String flashOk = WebUtil.consumeFlashSuccess(session);
String flashErr = WebUtil.consumeFlashError(session);

String editId = request.getParameter("edit");
String pname = "";
String dob = "";
String gender = "";
String phone = "";
String address = "";
boolean editing = false;
String pageMessage = "";

Integer editInt = WebUtil.parseIntOrNull(editId);
if (editId != null && !editId.trim().isEmpty()) {
    if (editInt != null) {
        try {
            PatientDao.Patient ep = PatientDao.findById(editInt.intValue());
            if (ep != null) {
                editing = true;
                pname = ep.patientName == null ? "" : ep.patientName;
                dob = ep.dob == null ? "" : ep.dob.toString();
                gender = ep.gender == null ? "" : ep.gender;
                phone = ep.phone == null ? "" : ep.phone;
                address = ep.address == null ? "" : ep.address;
            } else {
                pageMessage = "Patient not found.";
            }
        } catch (Exception e) {
            application.log("Patient edit load error", e);
            pageMessage = "Unable to load patient details.";
        }
    } else {
        pageMessage = "Invalid patient ID.";
    }
}
%>
<!DOCTYPE html>
<html>
<head>
    <title>Patient Management</title>
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="csrf-token" content="<%= WebUtil.esc(csrf) %>">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet">
    <style>
        body { background: #f1f7fb; color: #263746; font-family: Arial, sans-serif; margin: 0; }
        .hospital-header { background: #087eaa; color: white; padding: 22px 40px; }
        .hospital-header h1 { font-size: 28px; font-weight: bold; margin: 0; }
        .hospital-header p { margin: 6px 0 0; font-size: 14px; color: #e4f5fc; }
        .hospital-nav { background: white; padding: 15px 40px; border-bottom: 1px solid #dce8ee; }
        .hospital-nav a { text-decoration: none; color: #087eaa; font-weight: bold; margin-right: 25px; font-size: 14px; }
        .hospital-nav a:hover { color: #045577; }
        .patient-container { max-width: 1150px; margin: 35px auto; padding: 0 18px; }
        .patient-card { background: white; border-radius: 13px; padding: 30px; box-shadow: 0 3px 18px rgba(30,80,110,0.08); }
        .section-title { color: #087eaa; font-size: 23px; font-weight: bold; margin-bottom: 8px; }
        .section-subtitle { color: #758795; font-size: 14px; margin-bottom: 25px; }
        .registration-card { border: 1px solid #e3edf3; border-radius: 10px; overflow: hidden; }
        .registration-heading { background: #087eaa; color: white; padding: 15px 20px; font-weight: bold; }
        .registration-body { padding: 25px; }
        .form-label { font-weight: 600; font-size: 14px; color: #34495e; }
        .form-control, .form-select { border: 1px solid #ccdbe3; border-radius: 7px; padding: 11px 12px; }
        .form-control:focus, .form-select:focus { border-color: #087eaa; box-shadow: 0 0 0 3px rgba(8,126,170,0.12); }
        .btn-primary { background: #087eaa; border-color: #087eaa; }
        .btn-primary:hover { background: #056488; border-color: #056488; }
        .patient-table { min-width: 750px; width: 100%; }
        .patient-table thead th { background: #087eaa; color: white; padding: 15px; white-space: nowrap; font-size: 14px; }
        .patient-table tbody td { padding: 14px; border-bottom: 1px solid #e4edf2; font-size: 14px; vertical-align: middle; }
        .patient-table tbody tr:nth-child(even) { background: #f3f9fc; }
        .patient-table tbody tr:hover { background: #e5f4fa; }
        .search-status { font-size: 13px; color: #087eaa; margin: 12px 0; }
        .hospital-footer { text-align: center; color: #82939e; padding: 25px; font-size: 13px; }
        .react-search-indicator { display: inline-flex; align-items: center; gap: 7px; font-size: 13px; color: #087eaa; }
        .react-search-indicator i { color: #198754; }
        @media(max-width:650px) {
            .hospital-header { padding: 20px; }
            .hospital-header h1 { font-size: 22px; }
            .hospital-nav { padding: 15px; line-height: 2.5; }
            .hospital-nav a { margin-right: 12px; }
            .patient-card { padding: 17px; }
            .registration-body { padding: 18px; }
            .patient-container { margin: 20px auto; padding: 0 12px; }
        }
    </style>
    <link rel="stylesheet" href="css/theme.css">
</head>
<body>
<%@ include file="topbar.jspf" %>

<div class="hospital-header">
    <h1>CuraNova</h1>
    <p>Patient Management</p>
</div>
<div class="hospital-nav">
    <a href="index.jsp">Home</a>
    <a href="bookAppointment.jsp">Book Appointment</a>
    <a href="viewAppointments.jsp">Appointments</a>
    <a href="patientHistory.jsp">Patient History</a>
</div>

<div class="patient-container">
    <div class="patient-card">
        <h2 class="section-title">Patient Registration</h2>
        <p class="section-subtitle">Register, update and manage patient information.</p>

        <% if (!flashOk.isEmpty()) { %>
            <div class="alert alert-success"><%= WebUtil.esc(flashOk) %></div>
        <% } %>
        <% if (!flashErr.isEmpty()) { %>
            <div class="alert alert-danger"><%= WebUtil.esc(flashErr) %></div>
        <% } %>
        <% if (!pageMessage.isEmpty()) { %>
            <div class="alert alert-warning"><%= WebUtil.esc(pageMessage) %></div>
        <% } %>

        <div class="registration-card mb-4">
            <div class="registration-heading">
                <i class="bi bi-person-plus-fill me-2"></i>
                <%= editing ? "Update Patient Details" : "New Patient Registration" %>
            </div>
            <div class="registration-body">
                <form action="savePatient.jsp" method="post">
                    <input type="hidden" name="_csrf" value="<%= WebUtil.esc(csrf) %>">
                    <input type="hidden" name="patient_id" value="<%= editing ? WebUtil.esc(editId) : "" %>">

                    <div class="row g-3">
                        <div class="col-md-6">
                            <label class="form-label">Patient Name</label>
                            <input type="text" class="form-control" name="name" placeholder="Enter patient name"
                                   value="<%= WebUtil.esc(pname) %>" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label">Date of Birth</label>
                            <input type="date" class="form-control" name="dob" value="<%= WebUtil.esc(dob) %>">
                        </div>
                        <div class="col-md-6">
                            <label class="form-label">Gender</label>
                            <select class="form-select" name="gender" required>
                                <option value="">Select Gender</option>
                                <option value="Male" <%= "Male".equals(gender) ? "selected" : "" %>>Male</option>
                                <option value="Female" <%= "Female".equals(gender) ? "selected" : "" %>>Female</option>
                                <option value="Other" <%= "Other".equals(gender) ? "selected" : "" %>>Other</option>
                            </select>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label">Phone Number</label>
                            <input type="tel" class="form-control" name="phone" placeholder="Enter 10 digit phone number"
                                   pattern="[0-9]{10}" maxlength="10" value="<%= WebUtil.esc(phone) %>" required>
                        </div>
                        <div class="col-12">
                            <label class="form-label">Address</label>
                            <textarea class="form-control" name="address" rows="3" placeholder="Enter patient address"><%= WebUtil.esc(address) %></textarea>
                        </div>
                    </div>

                    <hr class="my-4">
                    <div class="d-flex flex-wrap gap-2">
                        <button type="submit" class="btn btn-primary px-4">
                            <i class="bi bi-check-circle me-1"></i>
                            <%= editing ? "Update Patient" : "Register Patient" %>
                        </button>
                        <button type="reset" class="btn btn-outline-secondary">
                            <i class="bi bi-arrow-counterclockwise me-1"></i> Reset
                        </button>
                        <% if (editing) { %>
                            <a href="patients.jsp" class="btn btn-outline-danger">Cancel</a>
                        <% } %>
                    </div>
                </form>
            </div>
        </div>

        <hr class="my-4">

        <h2 class="section-title">Registered Patients</h2>
        <p class="section-subtitle">Search and manage existing patient records.</p>

        <form id="patientSearchForm">
            <div class="mb-3">
                <label class="form-label">Search by Patient ID, Name or Phone</label>
                <input type="text" id="patientSearch" class="form-control" placeholder="Enter patient ID, patient name or phone number">
            </div>
            <div class="d-flex gap-2">
                <button type="submit" class="btn btn-primary"><i class="bi bi-search me-1"></i> Search</button>
                <button type="button" id="showAllButton" class="btn btn-success"><i class="bi bi-arrow-repeat me-1"></i> Show All</button>
            </div>
        </form>

        <div class="search-status" id="react-search-root">Loading patient records...</div>

        <div class="table-responsive mt-3">
            <table class="table patient-table">
                <thead>
                    <tr><th>Patient ID</th><th>Name</th><th>Gender</th><th>Phone</th><th>Actions</th></tr>
                </thead>
                <tbody id="patientResults">
                    <tr><td colspan="5" class="text-center py-4">Loading patients...</td></tr>
                </tbody>
            </table>
        </div>
    </div>
</div>

<div class="hospital-footer">CuraNova Hospital Management &copy; 2026</div>

<div class="modal fade" id="deletePatientModal" tabindex="-1">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content border-0 rounded-4 shadow">
            <div class="modal-header bg-danger text-white">
                <h5 class="modal-title fw-bold"><i class="bi bi-exclamation-triangle me-2"></i> Delete Patient</h5>
                <button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal" aria-label="Close"></button>
            </div>
            <form action="deletePatient.jsp" method="post">
                <input type="hidden" name="_csrf" value="<%= WebUtil.esc(csrf) %>">
                <input type="hidden" name="id" id="deletePatientIdInput">
                <div class="modal-body text-center py-4">
                    <i class="bi bi-trash text-danger" style="font-size:45px;"></i>
                    <h4 class="mt-3">Are you sure?</h4>
                    <p class="text-muted mb-0">
                        You are about to delete patient <strong id="deletePatientName"></strong>. This action cannot be undone.
                    </p>
                </div>
                <div class="modal-footer justify-content-center">
                    <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-danger"><i class="bi bi-trash me-1"></i> Yes, Delete</button>
                </div>
            </form>
        </div>
    </div>
</div>

<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
<script src="https://unpkg.com/react@18/umd/react.development.js"></script>
<script src="https://unpkg.com/react-dom@18/umd/react-dom.development.js"></script>
<script>
const SearchStatus = () => {
    const [status, setStatus] = React.useState("Loading patient records...");
    React.useEffect(() => {
        window.updatePatientSearchStatus = setStatus;
        return () => { delete window.updatePatientSearchStatus; };
    }, []);
    return React.createElement("span", { className: "react-search-indicator" },
        React.createElement("i", { className: "bi bi-info-circle-fill" }),
        status
    );
};
ReactDOM.createRoot(document.getElementById("react-search-root")).render(React.createElement(SearchStatus));
</script>
<script>
const searchForm = document.getElementById("patientSearchForm");
const searchInput = document.getElementById("patientSearch");
const results = document.getElementById("patientResults");
const showAllButton = document.getElementById("showAllButton");
let currentRequest = null;

function updateReactStatus(text) {
    if (window.updatePatientSearchStatus) window.updatePatientSearchStatus(text);
}

function searchPatients() {
    const keyword = searchInput.value.trim();
    if (currentRequest) currentRequest.abort();
    currentRequest = new AbortController();
    updateReactStatus("Loading patient records...");
    results.innerHTML = '<tr><td colspan="5" class="text-center py-4"><div class="spinner-border spinner-border-sm text-primary"></div> Loading...</td></tr>';
    const params = new URLSearchParams();
    params.append("ajax", "1");
    params.append("search", keyword);

    fetch("patients.jsp?" + params.toString(), { method: "GET", signal: currentRequest.signal })
    .then(response => {
        if (!response.ok) throw new Error("Server error: " + response.status);
        return response.text();
    })
    .then(html => {
        results.innerHTML = html;
        updateReactStatus(keyword === "" ? "Showing all registered patients." : "Search results for: " + keyword);
    })
    .catch(error => {
        if (error.name === "AbortError") return;
        results.innerHTML = '<tr><td colspan="5" class="text-center text-danger py-4">Unable to load patient records.</td></tr>';
        updateReactStatus("Unable to load records. Please try again.");
    });
}

searchForm.addEventListener("submit", function(event) { event.preventDefault(); searchPatients(); });
showAllButton.addEventListener("click", function() { searchInput.value = ""; searchPatients(); });
results.addEventListener("click", function(event) {
    const deleteButton = event.target.closest(".delete-patient-btn");
    if (!deleteButton) return;
    document.getElementById("deletePatientIdInput").value = deleteButton.dataset.patientId;
    document.getElementById("deletePatientName").textContent = deleteButton.dataset.patientName;
    bootstrap.Modal.getOrCreateInstance(document.getElementById("deletePatientModal")).show();
});
searchPatients();
</script>
</body>
</html>
