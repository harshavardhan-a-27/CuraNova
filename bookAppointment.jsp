<%@ include file="auth.jsp" %>
<%@ page import="java.util.List, com.hospital.dao.DoctorDao, com.hospital.util.WebUtil" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%
String csrf = WebUtil.getCsrfToken(request);
String prefillCode = WebUtil.trimToEmpty(request.getParameter("code"));
String flashErr = WebUtil.consumeFlashError(session);
List<DoctorDao.Doctor> doctors = null;
String docErr = "";
try {
    doctors = DoctorDao.findAvailable();
} catch (Exception e) {
    application.log("Doctor loading error", e);
    docErr = "Unable to load doctors";
}
%>
<!DOCTYPE html>
<html>
<head>
    <title>Book Appointment</title>
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <link rel="stylesheet" href="css/style.css">
    <style>
        .date-popup-overlay {
            display: none; position: fixed; inset: 0; background: rgba(0, 0, 0, 0.55);
            z-index: 9999; align-items: center; justify-content: center; padding: 20px;
        }
        .date-popup {
            background: white; width: 100%; max-width: 400px; padding: 30px; border-radius: 12px;
            text-align: center; box-shadow: 0 10px 35px rgba(0,0,0,0.2); animation: popupShow 0.25s ease;
        }
        .date-popup-icon {
            width: 55px; height: 55px; border-radius: 50%; background: #fff0ed; color: #dc5145;
            font-size: 30px; font-weight: bold; display: flex; align-items: center; justify-content: center;
            margin: 0 auto 15px;
        }
        .date-popup h3 { color: #087cae; margin-bottom: 12px; }
        .date-popup p { color: #536477; line-height: 1.5; margin-bottom: 22px; }
        .date-popup button {
            background: #006b91; color: white; border: none; padding: 11px 25px;
            border-radius: 7px; cursor: pointer; font-weight: bold;
        }
        .date-popup button:hover { background: #005273; }
        @keyframes popupShow {
            from { opacity: 0; transform: scale(0.9); }
            to { opacity: 1; transform: scale(1); }
        }
        .react-booking-summary {
            background: #f1f7fb; border-left: 4px solid #087eaa; border-radius: 7px;
            padding: 12px 15px; margin-top: 20px; color: #536477; font-size: 13px; line-height: 1.7;
        }
        .react-booking-summary strong { color: #087eaa; }
        .react-booking-summary .summary-title { font-weight: bold; color: #263746; margin-bottom: 4px; }
    </style>
    <link href="https://cdn.jsdelivr.net/npm/bootstrap-icons@1.11.3/font/bootstrap-icons.min.css" rel="stylesheet">
    <link rel="stylesheet" href="css/theme.css">
</head>
<body>
<%@ include file="topbar.jspf" %>

<div class="header">
    <h1>CuraNova</h1>
    <p>Appointment Booking</p>
</div>
<div class="nav">
    <a href="index.jsp">Home</a>
    <a href="patients.jsp">Patients</a>
    <a href="viewAppointments.jsp">Appointments</a>
    <a href="patientHistory.jsp">Patient History</a>
</div>

<div class="container">
<div class="card">
    <h2>Book Appointment</h2>
    <p class="subtitle">Search for a registered patient and book a visit.</p>

    <% if (!flashErr.isEmpty()) { %>
      <div style="background:#fde8e8;color:#b02a37;padding:12px 15px;border-radius:7px;margin-bottom:18px;font-size:14px;">
        <%= WebUtil.esc(flashErr) %>
      </div>
    <% } %>

    <form id="appointmentForm" action="addAppointment.jsp" method="post">
        <input type="hidden" name="_csrf" value="<%= WebUtil.esc(csrf) %>">
        <div class="form-group">
            <label>Patient ID</label>
            <input type="text" name="patient_code" id="patientCode" placeholder="Example: PAT123456"
                   value="<%= WebUtil.esc(prefillCode) %>" required>
        </div>

        <div class="form-group">
            <label>Select Doctor</label>
            <select name="doctor" id="doctorSelect" required>
                <option value="">Select Doctor</option>
                <% if (!docErr.isEmpty()) { %>
                    <option value=""><%= WebUtil.esc(docErr) %></option>
                <% } else if (doctors != null) {
                     for (DoctorDao.Doctor d : doctors) { %>
                    <option value="<%= WebUtil.esc(d.doctorName) %>">
                        <%= WebUtil.esc(d.doctorName) %> - <%= WebUtil.esc(d.specialization) %>
                    </option>
                <%   }
                   } %>
            </select>
        </div>

        <div class="form-group">
            <label>Appointment Date</label>
            <input type="date" id="appointmentDate" name="date" required>
        </div>

        <div class="form-group">
            <label>Appointment Time</label>
            <select id="appointmentTime" name="time" required>
                <option value="">Select Time</option>
                <option value="09:00">09:00 AM</option>
                <option value="09:30">09:30 AM</option>
                <option value="10:00">10:00 AM</option>
                <option value="10:30">10:30 AM</option>
                <option value="11:00">11:00 AM</option>
                <option value="11:30">11:30 AM</option>
                <option value="12:00">12:00 PM</option>
                <option value="14:00">02:00 PM</option>
                <option value="14:30">02:30 PM</option>
                <option value="15:00">03:00 PM</option>
                <option value="15:30">03:30 PM</option>
                <option value="16:00">04:00 PM</option>
            </select>
        </div>

        <div class="form-group">
            <label>Reason for Appointment</label>
            <input type="text" name="reason" id="appointmentReason" required>
        </div>

        <div id="react-booking-root"></div>

        <button type="submit" class="btn">Book Appointment</button>
    </form>
</div>
</div>

<div class="footer">CuraNova Hospital Management &copy; 2026</div>

<div class="date-popup-overlay" id="datePopup">
    <div class="date-popup">
        <div class="date-popup-icon">!</div>
        <h3>Invalid Appointment Date</h3>
        <p id="popupMessage">Please select a valid future appointment date and time.</p>
        <button type="button" onclick="closeDatePopup()">OK, Got It</button>
    </div>
</div>

<script src="https://unpkg.com/react@18/umd/react.development.js"></script>
<script src="https://unpkg.com/react-dom@18/umd/react-dom.development.js"></script>
<script>
const BookingSummary = ({ patient, doctor, date, time }) => {
    const hasSelection = patient || doctor || date || time;
    return React.createElement("div", { className: "react-booking-summary" },
        React.createElement("div", { className: "summary-title" }, "Appointment Summary"),
        React.createElement("div", null, React.createElement("strong", null, "Patient ID: "), patient || "Not entered"),
        React.createElement("div", null, React.createElement("strong", null, "Doctor: "), doctor || "Not selected"),
        React.createElement("div", null, React.createElement("strong", null, "Date: "), date || "Not selected"),
        React.createElement("div", null, React.createElement("strong", null, "Time: "), time || "Not selected"),
        React.createElement("div", { style: { marginTop: "5px", color: hasSelection ? "#087eaa" : "#758795" } },
            hasSelection ? "Your appointment details are being updated." : "Select your appointment details to see a summary."
        )
    );
};

const BookingSummaryApp = () => {
    const [patient, setPatient] = React.useState(document.getElementById("patientCode").value || "");
    const [doctor, setDoctor] = React.useState("");
    const [date, setDate] = React.useState("");
    const [time, setTime] = React.useState("");
    React.useEffect(() => {
        const patientInput = document.getElementById("patientCode");
        const doctorInput = document.getElementById("doctorSelect");
        const dateInput = document.getElementById("appointmentDate");
        const timeInput = document.getElementById("appointmentTime");
        const updatePatient = () => setPatient(patientInput.value);
        const updateDoctor = () => setDoctor(doctorInput.value);
        const updateDate = () => setDate(dateInput.value);
        const updateTime = () => setTime(timeInput.value);
        patientInput.addEventListener("input", updatePatient);
        doctorInput.addEventListener("change", updateDoctor);
        dateInput.addEventListener("change", updateDate);
        timeInput.addEventListener("change", updateTime);
        return () => {
            patientInput.removeEventListener("input", updatePatient);
            doctorInput.removeEventListener("change", updateDoctor);
            dateInput.removeEventListener("change", updateDate);
            timeInput.removeEventListener("change", updateTime);
        };
    }, []);
    return React.createElement(BookingSummary, { patient, doctor, date, time });
};

ReactDOM.createRoot(document.getElementById("react-booking-root")).render(React.createElement(BookingSummaryApp));
</script>
<script>
const dateInput = document.getElementById("appointmentDate");
const timeInput = document.getElementById("appointmentTime");
const appointmentForm = document.getElementById("appointmentForm");

function getToday() {
    const now = new Date();
    return now.getFullYear() + "-" + String(now.getMonth() + 1).padStart(2, "0") + "-" + String(now.getDate()).padStart(2, "0");
}
dateInput.min = getToday();

function showDatePopup(message) {
    document.getElementById("popupMessage").textContent = message;
    document.getElementById("datePopup").style.display = "flex";
}
function closeDatePopup() {
    document.getElementById("datePopup").style.display = "none";
}

appointmentForm.addEventListener("submit", function(event) {
    const selectedDate = dateInput.value;
    const selectedTime = timeInput.value;
    const today = getToday();
    if (!selectedDate || selectedDate < today) {
        event.preventDefault();
        showDatePopup("Please select a valid future appointment date. Previous dates cannot be booked.");
        return;
    }
    if (selectedDate === today && selectedTime) {
        const now = new Date();
        const [selectedHours, selectedMinutes] = selectedTime.split(":").map(Number);
        if (selectedHours * 60 + selectedMinutes <= now.getHours() * 60 + now.getMinutes()) {
            event.preventDefault();
            showDatePopup("The selected time has already passed. Please choose a future appointment time.");
            return;
        }
    }
});

const urlParams = new URLSearchParams(window.location.search);
if (urlParams.get("error") === "invalidDate") {
    showDatePopup("Please select a valid future appointment date and time. Previous dates cannot be booked.");
    window.history.replaceState({}, document.title, window.location.pathname);
}
</script>
</body>
</html>
