-- Optional: run in phpMyAdmin (hospitaldb). login.jsp also creates this automatically.
CREATE TABLE IF NOT EXISTS admins (
  admin_id INT AUTO_INCREMENT PRIMARY KEY,
  username VARCHAR(50) NOT NULL UNIQUE,
  password_hash CHAR(64) NOT NULL,
  full_name VARCHAR(100) NOT NULL DEFAULT 'Administrator',
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);
-- default login: admin / admin123  (SHA-256 hash)
INSERT IGNORE INTO admins (username, password_hash, full_name)
VALUES ('admin', SHA2('admin123',256), 'System Administrator');
