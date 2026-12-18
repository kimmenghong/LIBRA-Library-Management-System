# Libra API

Requires Java 17+, Maven 3.9+, and MySQL 8. Use a fresh `libra` development database.
In MySQL Workbench open `../database/create-database.sql` as a database administrator.
Set a strong project-user password in that script before executing the user and grant lines.
Spring applies its bundled schema and sample catalog automatically on startup. SQL copies are in `../database`.
Do not point this project at a production database.

Set `LIBRA_DB_PASSWORD` to your MySQL project-user password and, on first run, set
`LIBRA_STUDENT_PASSWORD` and `LIBRA_LIBRARIAN_PASSWORD` to distinct local passwords
of 10 or more characters. The optional seed users are `student@example.com` and
`librarian@example.com`. Changing these variables after first boot does not reset existing passwords.

PowerShell:

```powershell
$env:LIBRA_DB_PASSWORD = 'replace-with-your-local-db-password'
$env:LIBRA_STUDENT_PASSWORD = 'choose-a-local-student-password'
$env:LIBRA_LIBRARIAN_PASSWORD = 'choose-a-local-librarian-password'
mvn spring-boot:run
```

For bash, use `export NAME=value` for the same variables. The API listens on
`http://127.0.0.1:8080/api`. Check `/api/health`.
Run `python3 smoke_test.py` in a second terminal with the same librarian password.
The test creates disposable accounts and records; run it against a disposable database only.

Set `LIBRA_WEB_ORIGIN=http://localhost:5173` for Flutter web on that origin, or use
`adb reverse tcp:8080 tcp:8080` for Android with a local API. For a physical device on an isolated
trusted LAN, set `LIBRA_BIND=0.0.0.0` and use the development machine's LAN IP.
Do not put this HTTP development configuration on the public Internet.
MySQL settings can be overridden using `LIBRA_DB_URL` and `LIBRA_DB_USER`.
Configure `LIBRA_SEED_LOCATION=optional:classpath:no-sample-data.sql` if you do not want the sample catalog.

## API notes

Sign in through `POST /api/auth/login` with email and password. Pass returned tokens as
`Authorization: Bearer TOKEN`. Student self-registration cannot assign staff access.
Email recovery is not configured; the recovery endpoint returns an explicit 501 instead of claiming email was sent.
Password change with a current password is supported and revokes the account's other sessions.
Support tickets are saved locally; no external email is sent.
Events are local records; external attendance verification and payment processing are not configured.

A reservation starts as `RESERVED`. A librarian can mark it `READY` using
`POST /api/loans/{id}/ready` when copies are available. Marking a reservation ready
does not change stock. At pickup, librarian approval checks availability again and
records the checkout; a librarian must also confirm receipt of a physical return
before the copy becomes available again.

Librarians can view the local support inbox via `GET /api/staff/support-tickets`.
Filter by `?status=OPEN` or `?status=RESOLVED`; omit the filter for both.
Resolve or reopen an item with `POST /api/staff/support-tickets/{id}/status` and
a JSON body such as `{"status":"RESOLVED"}`. Student accounts cannot see or
modify the staff inbox. Updates are stored in the existing MySQL ticket table.

Student and librarian accounts can manage only their own profile photo.
`GET /api/profile` includes nullable `photoData`; `PUT /api/profile` accepts a
JPEG or PNG base64 data URI (decoded input and stored result both limited to
1 MiB, max 2048 × 2048), or null to remove. Omitting it preserves the previous
photo. The API re-encodes image pixels without embedded metadata. Photos are
not included in sign-in, registered-account, `/me`, or staff-list responses.
The photo table is added automatically when the API starts against an existing
Libra schema, without altering existing account columns.
