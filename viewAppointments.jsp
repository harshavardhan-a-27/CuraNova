<%@ include file="auth.jsp" %>
<%@ page import="java.time.*, java.util.List, com.hospital.dao.AppointmentDao, com.hospital.util.WebUtil" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" trimDirectiveWhitespaces="true" %>
<%
String action = request.getParameter("action");
String actor = (String) session.getAttribute("adminUser");

if ("update".equals(action)) {
    response.setContentType("text/plain;charset=UTF-8");
    try {
        Integer id = WebUtil.parseIntOrNull(request.getParameter("id"));
        String name = WebUtil.trimToEmpty(request.getParameter("name"));
        String phone = WebUtil.trimToEmpty(request.getParameter("phone"));
        String doctor = WebUtil.trimToEmpty(request.getParameter("doctor"));
        String dateStr = WebUtil.trimToEmpty(request.getParameter("date"));
        String timeStr = WebUtil.trimToEmpty(request.getParameter("time"));
        String reason = WebUtil.trimToEmpty(request.getParameter("reason"));

        if (id == null || name.isEmpty() || !phone.matches("[0-9]{10}") || doctor.isEmpty() || dateStr.isEmpty()) {
            response.getWriter().write("INVALID");
            return;
        }
        LocalDate date = LocalDate.parse(dateStr);
        LocalTime time = timeStr.isEmpty() ? null : LocalTime.parse(timeStr.length() == 5 ? timeStr + ":00" : timeStr);
        String res = AppointmentDao.updateAppointment(id.intValue(), name, phone, doctor, date, time, reason, null, null, actor);
        response.getWriter().write(res);
        return;
    } catch (Exception e) {
        application.log("Appointment update error", e);
        response.getWriter().write("ERROR");
        return;
    }
}

if ("delete".equals(action)) {
    response.setContentType("text/plain;charset=UTF-8");
    try {
        Integer id = WebUtil.parseIntOrNull(request.getParameter("id"));
        if (id == null) {
            response.getWriter().write("INVALID");
            return;
        }
        boolean deleted = AppointmentDao.delete(id.intValue(), actor);
        response.getWriter().write(deleted ? "OK" : "NOT_FOUND");
        return;
    } catch (Exception e) {
        application.log("Appointment delete error", e);
        response.getWriter().write("ERROR");
        return;
    }
}

String search = request.getParameter("search");
String doctorFilter = request.getParameter("doctorFilter");
String dateFilter = request.getParameter("dateFilter");

if ("1".equals(request.getParameter("ajax"))) {
    response.setContentType("text/html;charset=UTF-8");
    try {
        List<AppointmentDao.Appointment> list = AppointmentDao.findFiltered(search, doctorFilter, dateFilter, null, 500, 0);
        if (list.isEmpty()) {
%>
<tr>
    <td colspan="9" class="text-center py-5 text-muted">
        <i class="bi bi-calendar-x fs-2 d-block mb-2"></i>
        No appointments found.
    </td>
</tr>
<%
        } else {
            for (AppointmentDao.Appointment a : list) {
                String dateValue = a.appointmentDate == null ? "" : a.appointmentDate.toString();
                String timeValue = a.appointmentTime == null ? "" : a.appointmentTime.toString().substring(0, 5);
                LocalDateTime dt = null;
                if (a.appointmentDate != null) {
                    dt = a.appointmentTime == null
                        ? a.appointmentDate.toLocalDate().atStartOfDay()
                        : LocalDateTime.of(a.appointmentDate.toLocalDate(), a.appointmentTime.toLocalTime());
                }
                boolean completed = "Completed".equalsIgnoreCase(a.status) ||
                    (dt != null && dt.isBefore(LocalDateTime.now()) && !"Cancelled".equalsIgnoreCase(a.status));
                String status = completed ? "Completed" : "Upcoming";
                String statusClass = completed ? "bg-success-subtle text-success" : "bg-primary-subtle text-primary";
%>
<tr>
    <td><strong>#<%= a.id %></strong></td>
    <td><div class="fw-semibold"><%= WebUtil.esc(a.patientName) %></div></td>
    <td><%= WebUtil.esc(a.phone) %></td>
    <td><span class="doctor-label"><%= WebUtil.esc(a.doctor) %></span></td>
    <td><%= WebUtil.esc(dateValue) %></td>
    <td><%= timeValue.isEmpty() ? "-" : WebUtil.esc(timeValue) %></td>
    <td><%= (a.reason == null || a.reason.trim().isEmpty()) ? "-" : WebUtil.esc(a.reason) %></td>
    <td><span class="badge rounded-pill <%= statusClass %> px-3 py-2"><%= status %></span></td>
    <td>
        <div class="d-flex gap-2">
            <button type="button" class="btn btn-sm btn-outline-primary"
                    data-id="<%= a.id %>"
                    data-name="<%= WebUtil.esc(a.patientName) %>"
                    data-phone="<%= WebUtil.esc(a.phone) %>"
                    data-doctor="<%= WebUtil.esc(a.doctor) %>"
                    data-date="<%= WebUtil.esc(dateValue) %>"
                    data-time="<%= WebUtil.esc(timeValue) %>"
                    data-reason="<%= WebUtil.esc(a.reason) %>"
                    onclick="openEditModal(this)">
                <i class="bi bi-pencil"></i> Edit
            </button>
            <button type="button" class="btn btn-sm btn-outline-danger"
                    data-id="<%= a.id %>"
                    data-name="<%= WebUtil.esc(a.patientName) %>"
                    onclick="openDeleteModal(this)">
                <i class="bi bi-trash"></i> Delete
            </button>
        </div>
    </td>
</tr>
<%
            }
        }
    } catch (Exception e) {
        application.log("Appointment filter error", e);
%>
<tr>
    <td colspan="9" class="text-center text-danger py-4">Unable to load appointments.</td>
</tr>
<%
    }
    return;
}

String csrf = WebUtil.getCsrfToken(request);
String flashOk = WebUtil.consumeFlashSuccess(session);
List<String> doctorOptions = null;
try {
    doctorOptions = AppointmentDao.findDistinctDoctorsInAppointments();
} catch (Exception e) {
    application.log("Doctor list load error", e);
}
%>
<!DOCTYPE html>
<html>
<head>
    <title>Appointment Management</title>
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <meta name="csrf-token" content="<%= WebUtil.esc(csrf) %>">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet">
    <style>
        body { margin: 0; background: #f1f7fb; color: #263746; font-family: Arial, sans-serif; }
        .hospital-header { background: #087eaa; color: white; padding: 22px 40px; }
        .hospital-header h1 { margin: 0; font-size: 28px; font-weight: bold; }
        .hospital-header p { margin: 7px 0 0; color: #e4f5fc; font-size: 14px; }
        .hospital-nav { background: white; padding: 16px 40px; border-bottom: 1px solid #dce8ee; }
        .hospital-nav a { color: #087eaa; text-decoration: none; font-weight: bold; margin-right: 22px; font-size: 14px; }
        .main-container { max-width: 1350px; margin: 35px auto; padding: 0 20px; }
        .main-card { background: white; padding: 30px; border-radius: 13px; box-shadow: 0 3px 18px rgba(30,80,110,.08); }
        .section-title { color: #087eaa; font-weight: bold; }
        .subtitle { color: #758795; font-size: 14px; }
        .filter-box { background: #f7fafc; border: 1px solid #e1eaf0; border-radius: 10px; padding: 20px; }
        .form-label { font-weight: 600; font-size: 14px; }
        .form-control, .form-select { padding: 11px; border-radius: 7px; }
        .appointment-table { min-width: 1100px; width: 100%; margin-top: 15px; }
        .appointment-table thead th { background: #087eaa; color: white; padding: 15px 12px; font-size: 13px; white-space: nowrap; }
        .appointment-table tbody td { padding: 14px 12px; border-bottom: 1px solid #e5edf2; vertical-align: middle; font-size: 13px; }
        .appointment-table tbody tr:nth-child(even) { background: #f6fafc; }
        .appointment-table tbody tr:hover { background: #eaf5fa; }
        .doctor-label { display: inline-block; background: #e9f4fa; color: #087eaa; padding: 5px 9px; border-radius: 5px; font-weight: 600; }
        .hospital-footer { text-align: center; padding: 25px; color: #82939e; font-size: 13px; }
        .modal-content { border: none; border-radius: 13px; }
        .modal-header { background: #087eaa; color: white; }
        .delete-modal-header { background: #dc3545; }
        .modal-header .btn-close { filter: brightness(0) invert(1); }
        .toast-container { z-index: 1100; }
        .react-appointment-status { display: inline-flex; align-items: center; gap: 7px; color: #087eaa; font-size: 13px; margin-top: 9px; }
        .react-appointment-status i { color: #198754; }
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
    <p>Appointment Management</p>
</div>
<div class="hospital-nav">
    <a href="index.jsp">Home</a>
    <a href="patients.jsp">Patients</a>
    <a href="bookAppointment.jsp">Book Appointment</a>
    <a href="patientHistory.jsp">Patient History</a>
</div>

<div class="main-container">
<div class="main-card">
    <div class="d-flex justify-content-between align-items-center flex-wrap gap-3 mb-4">
        <div>
            <h2 class="section-title mb-1">Appointment Management</h2>
            <p class="subtitle mb-0">Search, filter, update and manage appointments.</p>
        </div>
        <div class="d-flex gap-2">
            <a href="api/export/appointments" id="exportCsvLink" class="btn btn-outline-success">
                <i class="bi bi-filetype-csv me-1"></i> Export CSV
            </a>
            <a href="bookAppointment.jsp" class="btn btn-primary">
                <i class="bi bi-plus-circle me-1"></i> Book New Appointment
            </a>
        </div>
    </div>

    <% if (!flashOk.isEmpty()) { %>
      <div class="alert alert-success alert-dismissible fade show">
        <%= WebUtil.esc(flashOk) %>
        <button type="button" class="btn-close" data-bs-dismiss="alert"></button>
      </div>
    <% } %>

    <div class="filter-box mb-4">
        <h6 class="fw-bold mb-3"><i class="bi bi-funnel me-2"></i> Search and Filter Appointments</h6>
        <form id="filterForm">
            <div class="row g-3">
                <div class="col-lg-4 col-md-6">
                    <label class="form-label">Search Appointment</label>
                    <input type="text" id="searchInput" class="form-control" placeholder="Appointment ID, Patient ID, name or phone">
                </div>
                <div class="col-lg-3 col-md-6">
                    <label class="form-label">Filter by Doctor</label>
                    <select id="doctorFilter" class="form-select">
                        <option value="">All Doctors</option>
                        <% if (doctorOptions != null) {
                             for (String docName : doctorOptions) { %>
                            <option value="<%= WebUtil.esc(docName) %>"><%= WebUtil.esc(docName) %></option>
                        <%   }
                           } %>
                    </select>
                </div>
                <div class="col-lg-3 col-md-6">
                    <label class="form-label">Appointment Date</label>
                    <input type="date" id="dateFilter" class="form-control">
                </div>
                <div class="col-lg-2 col-md-6 d-flex align-items-end">
                    <button type="submit" class="btn btn-primary w-100"><i class="bi bi-search me-1"></i> Apply</button>
                </div>
            </div>
            <div class="mt-3">
                <button type="button" id="clearFilters" class="btn btn-outline-secondary btn-sm">
                    <i class="bi bi-arrow-counterclockwise me-1"></i> Clear Filters
                </button>
            </div>
        </form>
    </div>

    <div class="d-flex justify-content-between align-items-center flex-wrap gap-2 mb-3">
        <h5 class="fw-bold mb-0">All Appointments</h5>
        <span id="resultMessage" class="text-muted small">Loading appointments...</span>
    </div>

    <div id="react-appointment-root"></div>

    <div class="table-responsive">
        <table class="table appointment-table">
            <thead>
                <tr>
                    <th>ID</th><th>Patient Name</th><th>Phone</th><th>Doctor</th>
                    <th>Date</th><th>Time</th><th>Reason</th><th>Status</th><th>Actions</th>
                </tr>
            </thead>
            <tbody id="appointmentResults">
                <tr><td colspan="9" class="text-center py-4">Loading...</td></tr>
            </tbody>
        </table>
    </div>
</div>
</div>

<!-- EDIT APPOINTMENT MODAL -->
<div class="modal fade" id="editModal" tabindex="-1">
    <div class="modal-dialog modal-dialog-centered modal-lg">
        <div class="modal-content">
            <div class="modal-header">
                <h5 class="modal-title"><i class="bi bi-pencil-square me-2"></i> Update Appointment</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <form id="editForm">
                <div class="modal-body">
                    <input type="hidden" name="id" id="editId">
                    <div class="row g-3">
                        <div class="col-md-6">
                            <label class="form-label">Patient Name</label>
                            <input type="text" class="form-control" name="name" id="editName" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label">Phone Number</label>
                            <input type="tel" class="form-control" name="phone" id="editPhone" pattern="[0-9]{10}" maxlength="10" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label">Doctor</label>
                            <input type="text" class="form-control" name="doctor" id="editDoctor" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label">Appointment Date</label>
                            <input type="date" class="form-control" name="date" id="editDate" required>
                        </div>
                        <div class="col-md-6">
                            <label class="form-label">Appointment Time</label>
                            <input type="time" class="form-control" name="time" id="editTime">
                        </div>
                        <div class="col-12">
                            <label class="form-label">Reason</label>
                            <textarea class="form-control" name="reason" id="editReason" rows="3"></textarea>
                        </div>
                    </div>
                </div>
                <div class="modal-footer">
                    <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Cancel</button>
                    <button type="submit" class="btn btn-primary" id="saveEditButton">
                        <i class="bi bi-check-circle me-1"></i> Save Changes
                    </button>
                </div>
            </form>
        </div>
    </div>
</div>

<!-- DELETE CONFIRMATION MODAL -->
<div class="modal fade" id="deleteModal" tabindex="-1">
    <div class="modal-dialog modal-dialog-centered">
        <div class="modal-content">
            <div class="modal-header delete-modal-header">
                <h5 class="modal-title"><i class="bi bi-exclamation-triangle me-2"></i> Delete Appointment</h5>
                <button type="button" class="btn-close" data-bs-dismiss="modal"></button>
            </div>
            <div class="modal-body text-center p-4">
                <i class="bi bi-trash3 text-danger" style="font-size:45px;"></i>
                <h5 class="mt-3">Are you sure?</h5>
                <p class="text-muted">You are about to delete appointment <strong id="deleteAppointmentName"></strong>. This action cannot be undone.</p>
                <input type="hidden" id="deleteId">
            </div>
            <div class="modal-footer justify-content-center">
                <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Cancel</button>
                <button type="button" class="btn btn-danger" id="confirmDeleteButton">
                    <i class="bi bi-trash me-1"></i> Yes, Delete
                </button>
            </div>
        </div>
    </div>
</div>

<!-- TOAST -->
<div class="toast-container position-fixed top-0 end-0 p-3">
    <div id="notificationToast" class="toast align-items-center text-bg-success border-0" role="alert" aria-live="assertive" aria-atomic="true">
        <div class="d-flex">
            <div class="toast-body" id="notificationMessage">Operation completed successfully.</div>
            <button type="button" class="btn-close btn-close-white me-2 m-auto" data-bs-dismiss="toast"></button>
        </div>
    </div>
</div>

<div class="hospital-footer">CuraNova Hospital Management &copy; 2026</div>
<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
<script src="https://unpkg.com/react@18/umd/react.development.js"></script>
<script src="https://unpkg.com/react-dom@18/umd/react-dom.development.js"></script>
<script src="js/app.js"></script>
<script>
const AppointmentStatus = ({ message }) => {
    return React.createElement("div", { className: "react-appointment-status" },
        React.createElement("i", { className: "bi bi-info-circle-fill" }), message
    );
};
const AppointmentStatusApp = () => {
    const [message, setMessage] = React.useState("Loading appointment records...");
    React.useEffect(() => {
        window.updateAppointmentStatus = setMessage;
        return () => { delete window.updateAppointmentStatus; };
    }, []);
    return React.createElement(AppointmentStatus, { message: message });
};
ReactDOM.createRoot(document.getElementById("react-appointment-root")).render(React.createElement(AppointmentStatusApp));
function updateReactStatus(message) {
    if (window.updateAppointmentStatus) window.updateAppointmentStatus(message);
}
</script>
<script>
const results = document.getElementById("appointmentResults");
const resultMessage = document.getElementById("resultMessage");
const searchInput = document.getElementById("searchInput");
const doctorFilter = document.getElementById("doctorFilter");
const dateFilter = document.getElementById("dateFilter");
const exportCsvLink = document.getElementById("exportCsvLink");
const editModalElement = document.getElementById("editModal");
const deleteModalElement = document.getElementById("deleteModal");
const editModal = new bootstrap.Modal(editModalElement);
const deleteModal = new bootstrap.Modal(deleteModalElement);
const notificationToast = new bootstrap.Toast(document.getElementById("notificationToast"), { delay: 3000 });
let activeController = null;

function showNotification(message, type = "success") {
    const toastElement = document.getElementById("notificationToast");
    toastElement.classList.remove("text-bg-success", "text-bg-danger", "text-bg-warning");
    toastElement.classList.add("text-bg-" + type);
    document.getElementById("notificationMessage").textContent = message;
    notificationToast.show();
}

function updateExportUrl() {
    const p = new URLSearchParams();
    p.append("search", searchInput.value.trim());
    p.append("doctorFilter", doctorFilter.value);
    p.append("dateFilter", dateFilter.value);
    exportCsvLink.href = "api/export/appointments?" + p.toString();
}

function loadAppointments() {
    if (activeController) activeController.abort();
    activeController = new AbortController();
    updateExportUrl();
    results.innerHTML = '<tr><td colspan="9" class="text-center py-4"><div class="spinner-border spinner-border-sm text-primary"></div> Loading appointments...</td></tr>';
    resultMessage.textContent = "Fetching records...";
    updateReactStatus("Loading appointment records...");

    const params = new URLSearchParams();
    params.append("ajax", "1");
    params.append("search", searchInput.value.trim());
    params.append("doctorFilter", doctorFilter.value);
    params.append("dateFilter", dateFilter.value);

    CuraNova.fetchWithCsrf("viewAppointments.jsp?" + params.toString(), { signal: activeController.signal })
    .then(response => {
        if (!response.ok) throw new Error("Server error: " + response.status);
        return response.text();
    })
    .then(html => {
        results.innerHTML = html;
        resultMessage.textContent = "Appointment records loaded.";
        updateReactStatus("Appointment records loaded successfully.");
    })
    .catch(error => {
        if (error.name === "AbortError") return;
        results.innerHTML = '<tr><td colspan="9" class="text-center text-danger py-4">Unable to load appointments.</td></tr>';
        resultMessage.textContent = "Loading failed.";
        updateReactStatus("Unable to load appointment records.");
    });
}

document.getElementById("filterForm").addEventListener("submit", function(event) { event.preventDefault(); loadAppointments(); });
document.getElementById("clearFilters").addEventListener("click", function() {
    searchInput.value = ""; doctorFilter.value = ""; dateFilter.value = ""; loadAppointments();
});

function openEditModal(button) {
    document.getElementById("editId").value = button.dataset.id;
    document.getElementById("editName").value = button.dataset.name;
    document.getElementById("editPhone").value = button.dataset.phone;
    document.getElementById("editDoctor").value = button.dataset.doctor;
    document.getElementById("editDate").value = button.dataset.date;
    document.getElementById("editTime").value = button.dataset.time;
    document.getElementById("editReason").value = button.dataset.reason;
    editModal.show();
}

document.getElementById("editForm").addEventListener("submit", function(event) {
    event.preventDefault();
    const form = this;
    if (!form.reportValidity()) return;
    const button = document.getElementById("saveEditButton");
    button.disabled = true;
    button.innerHTML = "Updating...";
    const formData = new FormData(form);
    formData.append("action", "update");

    CuraNova.fetchWithCsrf("viewAppointments.jsp", { method: "POST", body: new URLSearchParams(formData) })
    .then(response => response.text())
    .then(result => {
        const message = result.trim();
        if (message === "OK") {
            editModalElement.addEventListener("hidden.bs.modal", function onEditModalHidden() {
                editModalElement.removeEventListener("hidden.bs.modal", onEditModalHidden);
                loadAppointments();
                showNotification("Appointment updated successfully!");
            });
            editModal.hide();
        } else if (message === "INVALID") {
            showNotification("Please enter valid appointment details.", "danger");
        } else {
            showNotification("Update failed: " + message, "danger");
        }
    })
    .catch(() => showNotification("Unable to update appointment.", "danger"))
    .finally(() => {
        button.disabled = false;
        button.innerHTML = '<i class="bi bi-check-circle me-1"></i> Save Changes';
    });
});

function openDeleteModal(button) {
    document.getElementById("deleteId").value = button.dataset.id;
    document.getElementById("deleteAppointmentName").textContent = "#" + button.dataset.id + " - " + button.dataset.name;
    deleteModal.show();
}

document.getElementById("confirmDeleteButton").addEventListener("click", function() {
    const id = document.getElementById("deleteId").value;
    if (!id) return;
    const button = this;
    button.disabled = true;
    button.textContent = "Deleting...";
    const data = new URLSearchParams();
    data.append("action", "delete");
    data.append("id", id);

    CuraNova.fetchWithCsrf("viewAppointments.jsp", { method: "POST", body: data })
    .then(response => response.text())
    .then(result => {
        const message = result.trim();
        if (message === "OK") {
            deleteModalElement.addEventListener("hidden.bs.modal", function onDeleteModalHidden() {
                deleteModalElement.removeEventListener("hidden.bs.modal", onDeleteModalHidden);
                loadAppointments();
                showNotification("Appointment deleted successfully!");
            });
            deleteModal.hide();
        } else {
            showNotification("Delete failed: " + message, "danger");
        }
    })
    .catch(() => showNotification("Unable to delete appointment.", "danger"))
    .finally(() => {
        button.disabled = false;
        button.innerHTML = '<i class="bi bi-trash me-1"></i> Yes, Delete';
    });
});

document.addEventListener("DOMContentLoaded", function() { loadAppointments(); });
</script>
</body>
</html>
