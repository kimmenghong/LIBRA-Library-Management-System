# LIBRA Library Management System

An editable Flutter library app, Java Spring Boot API, and MySQL database. The gold, navy, and ivory interface follows the supplied [LIBRA Mobile App](https://www.figma.com/design/vNeD7H4LKXb3l4D3yFiQUH/LIBRA-Mobile-App) PDF exports. Native widgets replace the static Figma controls, and the real device provides the status bar. The source ZIP includes original interface code and selected book/library art, not copies of the complete PDF screens.

## Quick start in VS Code

1. Install Flutter 3.32.8 or a compatible Flutter SDK, the VS Code Flutter extension, and Docker Desktop with Compose. Install Android Studio/SDK for an emulator; on Mac, install Xcode to run iOS Simulator. You can also run with Chrome.
2. Extract this ZIP and open its root folder in VS Code. Copy `.env.example` to `.env` (`Copy-Item .env.example .env` in PowerShell; `cp .env.example .env` on macOS/Linux). Choose four different local passwords. Both test-account passwords need at least 10 characters. Never commit `.env`.
3. Run `docker compose up --build -d` from the root. Wait for <http://localhost:8080/api/health> to show `{"status":"ok"}`. If it does not, check `docker compose ps` and `docker compose logs api mysql`.
4. Open a second terminal: `cd mobile`, then `flutter pub get`. Run the **LIBRA** VS Code launcher or use:
   - Android emulator / iOS Simulator: `flutter devices`, then `flutter run -d <device-id>`
   - Chrome: `flutter run -d chrome --web-hostname localhost --web-port 5173`
5. Use `student@example.com` or `librarian@example.com` with the respective password you entered in `.env`. Use the same backend for both roles. The Android emulator uses `10.0.2.2`; Chrome and iOS Simulator use `localhost`. For a different local API use `--dart-define=LIBRA_API=http://HOST:PORT/api`. Compose is loopback-only. Use HTTPS and proper secrets management for any public deployment.

`docker compose down` stops services and keeps the database volume. Changing the passwords in `.env` later does not change existing database or user credentials.

### MySQL Workbench

With Compose, choose Standard TCP/IP, host **127.0.0.1**, port **3307**, user **libra_app**, schema **libra**, and your `LIBRA_DB_PASSWORD`. In Schemas → libra → Tables, right-click a table and choose **Select Rows – Limit 1000**. The API automatically initializes the project's tables and sample data.

Without Docker, install JDK 17+, Maven, and MySQL 8. Execute [database/create-database.sql](database/create-database.sql) in Workbench as a local MySQL administrator after replacing the placeholder and uncommenting the account setup. Then set the variables in [backend/README.md](backend/README.md) and run `mvn spring-boot:run` in the backend. Use your MySQL server's actual port (usually 3306) in Workbench. If running Flutter Web, set `LIBRA_WEB_ORIGIN=http://localhost:5173` before starting the API.

## Run the workflow

1. **Student:** Explore → Atomic Habits → Borrow Book → Confirm Borrow. The request appears in My Books. The library allows up to three open loans/requests per student.
2. **Librarian:** Requests → Approve when a copy can be checked out. The copy count drops, the seven-day due date is set, and the student is notified.
3. **Student:** My Books → Return Book → Request Return. **Librarian:** Requests → Returns → Confirm Received only after receiving the physical book. Inventory then increases.
4. Try reservation on a title with no copies, a review, a saved book, or a sample event registration. Support requests are written to MySQL. Open Workbench to inspect `support_tickets`.

## What is real and what is a preview

- MySQL stores accounts, catalog, loans, reservations, profile details, saved books, notifications, reviews, sample event registrations, and support messages. Passwords are hashed; server-side checks enforce roles.
- **No money is taken.** ABA KHQR, payment verification, and receipts are explicitly simulated; the student's fines and loans are not changed by a preview. Maps and QR cards are illustrative and non-scannable.
- Google/Apple sign-in and sending password reset email require external setup and are not enabled. An authenticated user can change their password. Support is in-app only; the app does not upload attachments or contact anyone.
- The six references that were not uploaded are interpreted from the existing LIBRA screens. The uploaded duplicates share their corresponding route. The screen crosswalk is [docs/design-coverage.md](docs/design-coverage.md).

## PDF-matching UI revision

This source includes the second, screen-layout matching pass. See [docs/visual-review.md](docs/visual-review.md) for matched layouts, test coverage, and intentional differences from the static exports.

## Librarian update

Open **Profile** to manage librarian account details. It no longer requests student-only saved books or borrowing history.

From **Librarian Home**, open **Borrow Requests**, **Process Returns**, **Overdue Loans**, **Support Inbox**, or **Manage Books**. The Support Inbox lets librarians read requests sent from the student app, mark them resolved, or reopen them; it does not send an email or reply. Only librarians can view or update the inbox.

For an existing hosted copy, redeploy both the Java backend and the rebuilt Flutter site/app to enable the new inbox. The existing MySQL schema already has the required ticket status column; this update does not require deleting or reseeding the database.

## Profile photos for students and librarians

Go to **Profile → Personal Information**, tap the camera button, choose a PNG or JPEG, and tap **Save Changes**. To clear it, tap **Remove Photo → Save Changes**. Photos are resized for avatars and saved to your account in MySQL. Email and library member ID stay read-only. On iOS, choose a JPEG or PNG from Files (export or save the picture there first if you only have it in Photos).

Restart the **updated backend** before using the updated mobile/web app. It creates the new avatar table automatically without dropping existing account data. With Compose, use the same project name, variables, and existing MySQL volume; run `docker compose up --build -d` and **do not** use `docker compose down -v`. For the browser, restart Flutter from the new `mobile` folder and reload the page.

Google and Apple sign-in, outgoing password-reset email, and real payments are not enabled. No unsupported sign-in option appears active.
