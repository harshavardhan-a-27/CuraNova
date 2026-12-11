<%@ include file="auth.jsp" %>
<%@ page import="java.util.List, com.hospital.dao.DoctorDao, com.hospital.util.WebUtil" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%
String csrf = WebUtil.getCsrfToken(request);
List<DoctorDao.Doctor> doctors = null;
String loadErr = "";
try {
    doctors = DoctorDao.findAllWithLoad();
} catch (Exception e) {
    application.log("Doctors load error", e);
    loadErr = "Unable to load doctors.";
}
%>
<!DOCTYPE html>
<html lang="en"><head>
<meta charset="UTF-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<meta name="csrf-token" content="<%= WebUtil.esc(csrf) %>">
<title>Doctors - CuraNova</title>
<link href="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/css/bootstrap.min.css" rel="stylesheet">
<link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet">
<link rel="stylesheet" href="css/theme.css">
</head><body>
<%@ include file="topbar.jspf" %>
<div class="cn-page">
  <div class="d-flex justify-content-between align-items-center flex-wrap gap-2 mb-2">
    <div>
      <h2 class="cn-title"><i class="bi bi-person-badge"></i> Medical Staff</h2>
      <p class="text-muted">Doctors, specialisations and availability with their appointment load.</p>
    </div>
    <button type="button" class="btn btn-primary" id="addDoctorBtn">
      <i class="bi bi-plus-circle me-1"></i> Add Doctor
    </button>
  </div>

  <% if (!loadErr.isEmpty()) { %>
    <div class="alert alert-danger"><%= WebUtil.esc(loadErr) %></div>
  <% } else { %>
  <div class="row g-3">
  <% for (DoctorDao.Doctor d : doctors) {
       boolean avail = "Available".equalsIgnoreCase(d.status);
       String st = d.startTime != null ? d.startTime.toString().substring(0, 5) : "09:00";
       String et = d.endTime != null ? d.endTime.toString().substring(0, 5) : "17:00";
  %>
    <div class="col-md-6 col-lg-4"><div class="doc-card">
      <div class="doc-avatar"><i class="bi bi-person-fill-add"></i></div>
      <div class="flex-grow-1">
        <div class="d-flex justify-content-between align-items-start gap-2">
          <h5 class="mb-0"><%= WebUtil.esc(d.doctorName) %></h5>
          <button type="button"
                  class="btn btn-sm btn-outline-primary edit-doc-btn"
                  data-id="<%= d.doctorId %>"
                  data-name="<%= WebUtil.esc(d.doctorName) %>"
                  data-spec="<%= WebUtil.esc(d.specialization) %>"
                  data-start="<%= WebUtil.esc(st) %>"
                  data-end="<%= WebUtil.esc(et) %>"
                  data-status="<%= WebUtil.esc(d.status) %>"
                  title="Edit doctor">
            <i class="bi bi-pencil"></i> Edit
          </button>
        </div>
        <div class="text-muted small"><%= WebUtil.esc(d.specialization) %></div>
        <div class="small mt-1"><i class="bi bi-clock"></i> <%= WebUtil.esc(d.startTime) %> - <%= WebUtil.esc(d.endTime) %></div>
        <div class="mt-2"><span class="badge <%= avail ? "bg-success" : "bg-secondary" %>"><%= WebUtil.esc(d.status) %></span>
          <span class="badge bg-light text-dark border"><%= d.appointmentCount %> appointments</span></div>
      </div></div></div>
  <% } %>
  </div>
  <% } %>
</div>

<!-- ADD / EDIT DOCTOR MODAL -->
<div class="modal fade" id="doctorModal" tabindex="-1">
  <div class="modal-dialog modal-dialog-centered">
    <div class="modal-content">
      <div class="modal-header bg-primary text-white">
        <h5 class="modal-title" id="doctorModalTitle">Edit Doctor</h5>
        <button type="button" class="btn-close btn-close-white" data-bs-dismiss="modal"></button>
      </div>
      <form id="doctorForm">
        <div class="modal-body">
          <input type="hidden" name="doctor_id" id="docId">
          <div class="mb-3">
            <label class="form-label">Doctor Name</label>
            <input type="text" name="doctor_name" id="docName" class="form-control" required>
          </div>
          <div class="mb-3">
            <label class="form-label">Specialization</label>
            <input type="text" name="specialization" id="docSpec" class="form-control" required>
          </div>
          <div class="row g-3 mb-3">
            <div class="col-6">
              <label class="form-label">Start Time</label>
              <input type="time" name="start_time" id="docStart" class="form-control" required>
            </div>
            <div class="col-6">
              <label class="form-label">End Time</label>
              <input type="time" name="end_time" id="docEnd" class="form-control" required>
            </div>
          </div>
          <div>
            <label class="form-label">Status</label>
            <select name="status" id="docStatus" class="form-select">
              <option value="Available">Available</option>
              <option value="On Leave">On Leave</option>
            </select>
          </div>
        </div>
        <div class="modal-footer">
          <button type="button" class="btn btn-outline-secondary" data-bs-dismiss="modal">Cancel</button>
          <button type="submit" class="btn btn-primary" id="saveDoctorBtn">Save Changes</button>
        </div>
      </form>
    </div>
  </div>
</div>

<div class="toast-container position-fixed top-0 end-0 p-3">
  <div id="docToast" class="toast align-items-center text-bg-success border-0" role="alert">
    <div class="d-flex">
      <div class="toast-body" id="docToastMsg">Saved</div>
      <button type="button" class="btn-close btn-close-white me-2 m-auto" data-bs-dismiss="toast"></button>
    </div>
  </div>
</div>

<div class="cn-footer">CuraNova Hospital Management &copy; 2026</div>
<script src="https://cdn.jsdelivr.net/npm/bootstrap@5.3.3/dist/js/bootstrap.bundle.min.js"></script>
<script src="js/app.js"></script>
<script>
(function () {
    var modalEl = document.getElementById("doctorModal");
    var modal = new bootstrap.Modal(modalEl);
    var form = document.getElementById("doctorForm");

    document.getElementById("addDoctorBtn").addEventListener("click", function () {
        document.getElementById("doctorModalTitle").textContent = "Add Doctor";
        document.getElementById("docId").value = "";
        document.getElementById("docName").value = "";
        document.getElementById("docSpec").value = "";
        document.getElementById("docStart").value = "09:00";
        document.getElementById("docEnd").value = "17:00";
        document.getElementById("docStatus").value = "Available";
        modal.show();
    });

    document.querySelectorAll(".edit-doc-btn").forEach(function (btn) {
        btn.addEventListener("click", function () {
            document.getElementById("doctorModalTitle").textContent = "Edit Doctor";
            document.getElementById("docId").value = btn.dataset.id;
            document.getElementById("docName").value = btn.dataset.name;
            document.getElementById("docSpec").value = btn.dataset.spec;
            document.getElementById("docStart").value = btn.dataset.start;
            document.getElementById("docEnd").value = btn.dataset.end;
            document.getElementById("docStatus").value = btn.dataset.status || "Available";
            modal.show();
        });
    });

    form.addEventListener("submit", function (e) {
        e.preventDefault();
        var saveBtn = document.getElementById("saveDoctorBtn");
        saveBtn.disabled = true;
        CuraNova.fetchWithCsrf("api/doctors", {
            method: "POST",
            body: new URLSearchParams(new FormData(form))
        })
        .then(function (r) { return r.json(); })
        .then(function (data) {
            if (data.ok) {
                modal.hide();
                window.location.reload();
            } else {
                CuraNova.showToast("docToast", "docToastMsg", data.error || "Unable to save doctor.", "danger");
            }
        })
        .catch(function () {
            CuraNova.showToast("docToast", "docToastMsg", "Network error while saving doctor.", "danger");
        })
        .finally(function () {
            saveBtn.disabled = false;
        });
    });
})();
</script>
</body></html>
