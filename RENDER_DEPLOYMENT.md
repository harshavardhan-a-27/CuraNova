# Deploy CuraNova on Render + TiDB Cloud

## 1. Push this project to GitHub

The `Dockerfile` must be in the repository root (the same level as `index.jsp`, `login.jsp`, `css/`, `js/`, and `WEB-INF/`). Do not set the Render Root Directory to `WEB-INF`.

## 2. Create the Render service

- Render Dashboard → New → Web Service.
- Connect the CuraNova GitHub repository.
- Runtime/environment: **Docker**.
- Root Directory: leave blank (repository root).
- Dockerfile Path: `./Dockerfile`.
- Docker Build Context Directory: `.` (repository root), if the field is shown.
- Create the service. The container uses Render's `PORT` environment variable automatically.

## 3. Configure TiDB Cloud connection variables

In TiDB Cloud, open the `hospitaldb` cluster/database connection details and copy the exact MySQL connection values. In Render → CuraNova service → Environment, add:

- `CURANOVA_DB_URL` = the full JDBC URL from TiDB connection details, beginning `jdbc:mysql://` and including the TiDB host, port, database name `hospitaldb`, and the TLS options supplied by TiDB.
- `CURANOVA_DB_USER` = the TiDB database username (often includes a cluster suffix; copy it exactly).
- `CURANOVA_DB_PASS` = the TiDB password.

Do not use `localhost`, `root`, or a blank password for the hosted database. Do not commit credentials to GitHub. If TiDB's generated URL is not already a JDBC URL, convert only the scheme/format as required by TiDB's MySQL-compatible JDBC instructions; preserve its host, port, database and TLS parameters.

## 4. Database tables and first login

On application startup, CuraNova creates missing `patients`, `doctors`, `appointments`, `admins`, and `audit_logs` tables without deleting existing data. If the `admins` table is empty, it creates this initial account:

- Username: `admin`
- Password: `admin123`

Sign in once, then change the default password before using real patient data. Do not use real patient information in a public/demo deployment.

You can verify the database tables in TiDB SQL Editor:

```sql
USE hospitaldb;
SHOW TABLES;
SELECT COUNT(*) FROM admins;
SELECT COUNT(*) FROM patients;
SELECT COUNT(*) FROM doctors;
SELECT COUNT(*) FROM appointments;
```

## 5. If deployment fails

Open Render → CuraNova → Logs. Look for the first `SEVERE`/`Caused by` message. A database authentication/TLS/connection error means the Render environment variables or TiDB network access settings are wrong; a Docker build error means the image did not build. The JSP app should be available at the Render service URL, with `/login.jsp` as the sign-in page.
