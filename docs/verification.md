# Verification

- **Backend:** Maven package passed targeting Java 17. The expanded HTTP smoke suite passed on MySQL 8.4.9 with 20 seeded catalog books and 3 events. It covered credentials and role authorization, profile edits and password change, saved books, review CRUD, event sign-up/cancellation, support tickets, notification read status, the three-loan limit, seven-day loans, staff approval and decline, ready-for-pickup status, physical return confirmation, and stock changes.
- **Flutter:** Flutter 3.32.8 static analysis returned no issues. Three tests passed: student sign-in and borrow request through the UI, librarian sign-in and approval through the UI, and API UTF-8/error handling. Widget tests run against a mock HTTP adapter; the backend suite runs against MySQL.
- Android and iOS platform projects are included. A native Android emulator and iOS/Xcode were not available for device builds in the verification environment. The source can be built with the matching platform tools described in the README.

## Visual revision

The updated widget suite includes a screen-size render sweep at 430 × 932, along with the original two borrowing/approval flow tests and the HTTP-adapter test. Representative screens were rendered as PNGs and compared side by side against the supplied references. The API and database were not changed for this visual revision.

## Librarian update

Targeted regressions cover Librarian Profile without student-only API reads, the role-specific Returns shortcut, and resolving and reopening a support ticket. The backend smoke test checks librarian access and verifies students cannot read or change support tickets.

Profile photo regression cases cover choosing, saving, and removing a photo in both Flutter roles. Backend smoke coverage exercises both roles, self-only access, persistence, replacement, removal, invalid uploads, metadata sanitization, and existing-database initialization. The revised Dart, Swift, and Kotlin sources were syntax-checked, and the browser file-picker module passed Dart analysis and compiled to JavaScript. The complete Flutter build/widget suite and native iOS/Android device runs were not rerun for this revision because the full Flutter SDK could not be downloaded in the verification environment.

Local test: run the updated API. Sign in as Student, open Profile → Personal Information, pick a JPEG/PNG, save, return to Profile, then refresh and check that it is still there. Remove it, save, and check that initials return. Repeat as Librarian. Then use Librarian Home → Support Inbox to resolve and reopen a message.
