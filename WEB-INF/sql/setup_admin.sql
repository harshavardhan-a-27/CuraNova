-- CuraNova core schema for a fresh MySQL/TiDB database.
-- Safe to run more than once. Existing records are not deleted.
CREATE TABLE IF NOT EXISTS patients (
  patient_id INT AUTO_INCREMENT PRIMARY KEY,
  patient_code VARCHAR(40) NOT NULL UNIQUE,
  patient_name VARCHAR(150) NOT NULL,
  dob DATE NULL,
  gender VARCHAR(20) NULL,
  phone VARCHAR(30) NULL,
  address TEXT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS doctors (
  doctor_id INT AUTO_INCREMENT PRIMARY KEY,
  doctor_name VARCHAR(150) NOT NULL UNIQUE,
  specialization VARCHAR(120) NULL,
  start_time TIME NULL,
  end_time TIME NULL,
  status VARCHAR(30) NOT NULL DEFAULT 'Available'
);

CREATE TABLE IF NOT EXISTS appointments (
  id INT AUTO_INCREMENT PRIMARY KEY,
  patient_id INT NULL,
  patient_name VARCHAR(150) NOT NULL,
  phone VARCHAR(30) NULL,
  doctor_id INT NULL,
  doctor VARCHAR(150) NOT NULL,
  appointment_date DATE NOT NULL,
  appointment_time TIME NULL,
  reason TEXT NULL,
  status VARCHAR(20) NOT NULL DEFAULT 'Scheduled',
  notes TEXT NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  INDEX idx_appointments_date (appointment_date),
  INDEX idx_appointments_patient (patient_id),
  INDEX idx_appointments_doctor_slot (doctor, appointment_date, appointment_time)
);

CREATE TABLE IF NOT EXISTS admins (
  admin_id INT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(50) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  full_name VARCHAR(100) NOT NULL DEFAULT 'Administrator',
  role VARCHAR(30) NOT NULL DEFAULT 'ADMIN',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS audit_logs (
  log_id INT AUTO_INCREMENT PRIMARY KEY,
  admin_username VARCHAR(50) NOT NULL,
  action VARCHAR(50) NOT NULL,
  entity_type VARCHAR(40) NOT NULL,
  entity_id VARCHAR(50) NULL,
  details VARCHAR(255) NULL,
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- The application creates a secure PBKDF2 admin account on first startup
-- if the admins table is empty. Do not insert a SHA-256 password manually.
