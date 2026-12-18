# LIBRA – Library Management System

<p align="center">
  <strong>A Modern Cross-Platform Library Management System</strong>
</p>

<p align="center">
  A digital library platform designed to simplify book discovery, borrowing, reservations, inventory management, and library operations through an integrated mobile and web application.
</p>

<p align="center">
  Flutter · Dart · Java · Spring Boot · MySQL
</p>

---

## Overview

LIBRA Library Management System is a full-stack, cross-platform application developed to modernize traditional library operations and improve the experience of students and librarians.

The platform provides students with a convenient way to explore books, check availability, submit borrowing requests, reserve books, manage their library activities, and receive notifications.

Librarians can use the management interface to maintain the book catalog, monitor inventory, process borrowing requests, approve returns, review overdue loans, and manage student support requests.

LIBRA combines a Flutter frontend, a Java Spring Boot backend, and a MySQL relational database to provide an integrated application for mobile and web platforms.

## Project Information

| Item | Description |
|---|---|
| Project Name | LIBRA Library Management System |
| Project Type | Full-Stack Library Management Application |
| Architecture | Client–Server Architecture |
| Frontend | Flutter and Dart |
| Backend | Java and Spring Boot |
| Database | MySQL |
| API Style | RESTful API |
| Mobile Framework | Flutter |
| Web Framework | Flutter Web |
| Build Tool | Maven |
| Backend Hosting | Railway |
| Database Hosting | Railway MySQL |
| Web Hosting | Firebase Hosting |
| Version Control | Git and GitHub |

## Project Objectives

The main objectives of LIBRA are:

- Digitalize traditional library management processes.
- Provide students with convenient access to library resources.
- Simplify book borrowing, reservation, and return procedures.
- Improve book inventory tracking and availability management.
- Provide librarians with centralized administrative tools.
- Maintain organized records of users, books, loans, and support requests.
- Improve communication through in-app notifications.
- Deliver a consistent experience across mobile and web platforms.
- Reduce manual work involved in everyday library operations.

## Key Features

### Student Features

- Account registration and login.
- Browse and explore the book catalog.
- Search and discover available books.
- View book information and availability.
- Submit book borrowing requests.
- Reserve books when copies are unavailable.
- View current loans and borrowing history.
- Submit book return requests.
- Save favorite books.
- Write and view book reviews.
- Manage personal profile information.
- Upload and update profile photos.
- Receive in-app notifications.
- Submit library support requests.

### Librarian Features

- Librarian authentication.
- Manage book information and inventory.
- Review student borrowing requests.
- Approve or reject borrowing requests.
- Manage book return requests.
- Confirm physical book returns.
- Monitor overdue loans.
- Review student support requests.
- Mark support requests as resolved.
- Reopen support requests when necessary.
- Manage librarian profile information.

### System Features

- Role-based access control.
- Secure password hashing.
- Centralized MySQL database.
- REST API communication.
- Cross-platform application interface.
- Sample data for demonstration.
- Database initialization scripts.
- Docker Compose support for local development.
- Cloud deployment support.

## Feature Breakdown

### Authentication and Account Management

- Student registration and login.
- Librarian login.
- Password hashing before database storage.
- Role-based authorization.
- User profile management.
- Profile photo upload and storage.

### Book Catalog Management

- Display the library book collection.
- View individual book details.
- Track book availability.
- Manage book information.
- Monitor available inventory.

### Borrowing and Reservation Management

- Submit borrowing requests.
- Review borrowing request status.
- Approve or reject requests through the librarian interface.
- Reserve books when copies are unavailable.
- Track borrowing records.
- Submit return requests.
- Confirm physical returns through librarian approval.

### Notifications and Communication

- In-app notifications.
- Borrowing status updates.
- Reservation-related updates.
- Library support requests.
- Support request status management.

### Student Profile and Engagement

- Personal profile information.
- Profile photo management.
- Saved books.
- Book reviews.
- Borrowing history.
- Personal library activity.

### Librarian Management

- Centralized management dashboard.
- Book catalog management.
- Borrowing request management.
- Return confirmation.
- Overdue loan monitoring.
- Student support inbox.

## System Architecture

LIBRA follows a client–server architecture. The Flutter application communicates with the Spring Boot backend through REST APIs. The backend processes application requests and interacts with the MySQL database.

```text
+---------------------------+
|       Flutter App         |
|                           |
|       Mobile / Web        |
+-------------+-------------+
              |
              | HTTP / REST API
              |
              v
+---------------------------+
|     Java Spring Boot      |
|                           |
| Authentication            |
| Business Logic             |
| Role Authorization         |
| API Controllers            |
| Database Operations        |
+-------------+-------------+
              |
              | SQL / JDBC
              |
              v
+---------------------------+
|       MySQL Database      |
|                           |
| User Accounts              |
| Book Catalog               |
| Borrowing Records          |
| Reservations               |
| Notifications              |
| Reviews and Support        |
+---------------------------+
```

### Deployment Architecture

```text
+---------------------------+
|       User Browser        |
+-------------+-------------+
              |
              v
+---------------------------+
|      Firebase Hosting     |
|                           |
|       Flutter Web         |
+-------------+-------------+
              |
              | REST API Requests
              |
              v
+---------------------------+
|         Railway           |
|                           |
|     Spring Boot Backend   |
+-------------+-------------+
              |
              |
              v
+---------------------------+
|      Railway MySQL        |
|                           |
|     Application Data      |
+---------------------------+
```

The frontend and backend are deployed separately. The Flutter web application is hosted through Firebase Hosting, while the backend and database use Railway services.

## Project Structure

The repository is organized into separate directories for the backend, frontend, database, documentation, and deployment configuration.

```text
LIBRA-Library-Management-System/
|
|-- backend/
|   |
|   |-- src/
|   |   |-- main/
|   |   |   |-- java/
|   |   |   |   `-- ...              # Spring Boot source code
|   |   |   |
|   |   |   `-- resources/
|   |   |       `-- ...              # Application configuration
|   |   |
|   |   `-- test/                    # Backend tests
|   |
|   |-- pom.xml                      # Maven configuration
|   `-- README.md                    # Backend documentation
|
|-- mobile/
|   |
|   |-- lib/                         # Flutter application source
|   |-- assets/                      # Images and other assets
|   |-- test/                        # Flutter tests
|   |-- pubspec.yaml                 # Flutter dependencies
|   `-- README.md                    # Frontend documentation
|
|-- database/
|   `-- create-database.sql          # Database initialization
|
|-- docs/
|   |-- design-coverage.md           # Design coverage documentation
|   `-- visual-review.md             # Visual review documentation
|
|-- docker-compose.yml               # Local Docker configuration
|-- .env.example                     # Environment variable template
|-- README.md                        # Main project documentation
`-- ...
```

## User Roles and Permissions

LIBRA provides separate application experiences for students and librarians.

| Role | Main Responsibilities |
|---|---|
| Student | Explore books, borrow, reserve, request returns, manage profile, and submit support requests |
| Librarian | Manage books, process borrowing requests, confirm returns, monitor loans, and manage support requests |

### Student Workflow

1. Register or log in to the application.
2. Browse the available book catalog.
3. Select a book and view its details.
4. Submit a borrowing request or reservation.
5. Check the request status.
6. Use the book after the borrowing request is approved.
7. Submit a return request when finished.
8. Track library activity through the student dashboard.

### Librarian Workflow

1. Log in to the librarian interface.
2. Review the management dashboard.
3. Manage the book catalog and inventory.
4. Review student borrowing requests.
5. Approve or reject requests.
6. Review book return requests.
7. Confirm physical book returns.
8. Monitor overdue loans.
9. Review and update student support requests.

## Database Architecture

LIBRA uses MySQL as its relational database management system.

The database stores the application's main operational information, including:

- User accounts and profile details.
- Book catalog and inventory.
- Borrowing records.
- Reservations.
- Saved books.
- Notifications.
- Book reviews.
- Sample event registrations.
- Library support messages.

### Database Initialization

The database initialization script is located at:

```text
database/create-database.sql
```

This script provides the database setup required for the application.

You can use MySQL Workbench or the MySQL command-line client to initialize the database.

## API Architecture

The backend provides REST API endpoints for communication between the Flutter frontend and the Spring Boot application.

The API is organized under the following base path:

```text
/api
```

### Confirmed API Examples

| Method | Endpoint | Purpose |
|---|---|---|
| GET | `/api/health` | Check backend health and database connectivity |
| POST | `/api/auth/login` | Authenticate a user |

The health endpoint also checks database connectivity.

Additional API operations support the application's authentication, book management, borrowing, reservations, user profiles, notifications, and support workflows.

For implementation details, refer to the backend source code and backend documentation.

## Security and Authentication

Security is an important part of LIBRA's application design.

The system includes:

- Password hashing before storage.
- Authentication through the backend.
- Role-based access control.
- Server-side authorization checks.
- Protected application operations.
- Environment-based configuration for sensitive settings.
- Database access through the backend rather than direct frontend connections.

Sensitive configuration values should be stored in environment variables and should not be committed to the public repository.

## Screenshots

Screenshots can be added here to demonstrate the application's interface and major workflows.

### Student Application

Add screenshots showing:

- Student login and registration.
- Student home dashboard.
- Book catalog.
- Book details.
- Borrowing and reservation screens.
- Borrowing history.
- Notifications.
- Student profile.

### Librarian Application

Add screenshots showing:

- Librarian login.
- Librarian dashboard.
- Book management.
- Inventory management.
- Borrowing request management.
- Return request management.
- Overdue loan monitoring.
- Support request inbox.

Example Markdown for adding screenshots:

```markdown
![Student Dashboard](docs/screenshots/student-dashboard.png)

![Book Catalog](docs/screenshots/book-catalog.png)

![Librarian Dashboard](docs/screenshots/librarian-dashboard.png)
```

Replace these example paths with the actual screenshot files in the repository.

## Technology Stack

### Frontend

| Technology | Purpose |
|---|---|
| Flutter | Cross-platform application development |
| Dart | Frontend programming language |
| Flutter Material | User interface components |
| Flutter Web | Web application deployment |

### Backend

| Technology | Purpose |
|---|---|
| Java | Backend programming language |
| Spring Boot | Backend application framework |
| Spring JDBC | Database connectivity |
| Maven | Dependency and build management |
| REST API | Frontend and backend communication |

### Database

| Technology | Purpose |
|---|---|
| MySQL | Relational database |
| MySQL Workbench | Database administration |
| SQL | Database queries and operations |

### Development and Deployment Tools

| Tool | Purpose |
|---|---|
| Visual Studio Code | Development environment |
| IntelliJ IDEA | Java development |
| Git | Version control |
| GitHub | Source code hosting |
| Docker | Containerization |
| Docker Compose | Local service orchestration |
| Postman | API testing |
| Railway | Backend and database hosting |
| Firebase Hosting | Flutter web hosting |

## Getting Started

Follow the instructions below to run LIBRA locally.

### Prerequisites

Install the following tools before starting:

- Git
- Flutter SDK
- Dart SDK
- Java Development Kit (JDK 17 or compatible with the project configuration)
- Maven
- MySQL Server
- MySQL Workbench (recommended)
- Visual Studio Code or IntelliJ IDEA
- Docker Desktop (optional)

Verify the installations:

```bash
git --version
flutter --version
dart --version
java -version
mvn -version
```

### Clone the Repository

```bash
git clone https://github.com/kimmenghong/LIBRA-Library-Management-System.git
```

Navigate to the project directory:

```bash
cd LIBRA-Library-Management-System
```

## Environment Configuration

The backend requires environment configuration for database connectivity and application security.

An example configuration file is provided:

```text
.env.example
```

Create your local environment configuration based on that template.

Do not upload actual passwords, database credentials, or secret keys to GitHub.

### Database Configuration

Configure the database connection using the environment variable names and format supported by the backend.

The production database connection must use the Railway MySQL service's connection information. Do not use Railway's private hostname from your local computer; use the appropriate public connection details when connecting externally.

## Database Setup

### Option 1: MySQL Workbench

1. Open MySQL Workbench.
2. Connect to your MySQL server.
3. Open the SQL script:

```text
database/create-database.sql
```

4. Execute the SQL script.
5. Confirm that the database and required tables have been created.

### Option 2: MySQL Command Line

You can also initialize the database through the MySQL command-line client.

```bash
mysql -u YOUR_USERNAME -p < database/create-database.sql
```

Replace `YOUR_USERNAME` with your MySQL username.

## Running the Application

### 1. Start the Backend

Open a terminal and navigate to the backend directory:

```bash
cd backend
```

Build the backend:

```bash
mvn clean package
```

Run the Spring Boot application:

```bash
mvn spring-boot:run
```

The backend should start using the configured application port.

### 2. Check Backend Health

After starting the backend, open:

```text
http://localhost:8080/api/health
```

The actual local port depends on the backend configuration.

A successful health response indicates that the backend is responding and its database health check has passed.

### 3. Start the Flutter Frontend

Open another terminal and navigate to the mobile directory:

```bash
cd mobile
```

Install Flutter dependencies:

```bash
flutter pub get
```

Run the application on a connected device or emulator:

```bash
flutter run
```

### 4. Run the Web Version

To run the Flutter application in a browser:

```bash
flutter run -d chrome
```

To create a production web build:

```bash
flutter build web --release
```

Configure the frontend API base URL for the environment where the backend is running.

## Docker Setup

LIBRA includes a Docker Compose configuration for local development.

From the project root, run:

```bash
docker compose up --build
```

To stop the services:

```bash
docker compose down
```

Make sure the required environment variables and Docker configuration are correctly set before starting the containers.

## Deployment

LIBRA uses separate hosting services for its frontend and backend.

### Backend Deployment – Railway

The Spring Boot backend is deployed through Railway.

General deployment workflow:

1. Push the backend changes to GitHub.
2. Open the Railway project.
3. Configure the backend service.
4. Add the required environment variables.
5. Configure the MySQL connection.
6. Deploy the backend.
7. Check the backend health endpoint.

Backend deployment URL:

```text
https://libra-library-management-system-production.up.railway.app
```

Health endpoint:

```text
https://libra-library-management-system-production.up.railway.app/api/health
```

### Database Deployment – Railway MySQL

The MySQL database is hosted as a Railway service.

The backend must use the correct Railway database connection settings, including the hostname, port, database name, username, and password.

Keep database credentials private.

### Frontend Deployment – Firebase Hosting

The Flutter web application is deployed through Firebase Hosting.

Build the web application:

```bash
cd mobile
flutter build web --release
```

Deploy the generated web build using the Firebase project configuration:

```bash
firebase deploy --only hosting
```

Frontend deployment URL:

```text
https://libra-library-system.web.app
```

Ensure that the Flutter application is configured to communicate with the deployed backend API before building the production version.

## Testing

Testing should cover the frontend, backend, database connectivity, and main application workflows.

### Backend Testing

Use the backend test directory:

```text
backend/src/test/
```

Run the Maven test command:

```bash
cd backend
mvn test
```

### Frontend Testing

Flutter tests are located in:

```text
mobile/test/
```

Run:

```bash
cd mobile
flutter test
```

### Manual Testing

Important workflows to verify include:

- Student registration and login.
- Librarian login.
- Book catalog loading.
- Book availability.
- Borrowing request submission.
- Librarian borrowing approval.
- Reservation submission.
- Return request submission.
- Librarian return confirmation.
- Notifications.
- Profile updates.
- Support request submission and management.
- Backend and database connectivity.

## Advantages of the Project

- Combines student and librarian workflows in one library management platform.
- Supports cross-platform development through Flutter.
- Uses a centralized MySQL database.
- Separates frontend and backend responsibilities.
- Provides REST API integration.
- Includes book borrowing, reservation, and return workflows.
- Supports inventory and overdue loan management.
- Provides role-based application access.
- Includes in-app notifications and support requests.
- Demonstrates practical full-stack software engineering concepts.
- Supports cloud deployment for the frontend and backend.

## Current Limitations

The following capabilities are not fully enabled or should be understood as demonstration features:

- Google and Apple sign-in require additional external configuration.
- Password reset email delivery is not enabled without an external email service.
- Payment processing is simulated; the application does not collect real payments.
- ABA KHQR, payment verification, and payment receipts are illustrative.
- Map displays and QR cards are illustrative and are not functional navigation or scannable payment features.
- Support requests are managed inside the application; they do not send emails or contact external support staff.
- The librarian support inbox can mark requests as resolved or reopen them, but does not send email replies.
- Support requests do not currently support file attachments.

## Future Improvements

Potential improvements for future development include:

- Integrate real email notifications and password reset services.
- Add Google and Apple authentication.
- Integrate real payment gateway functionality.
- Improve book recommendation and discovery features.
- Add barcode or QR-based book identification.
- Improve reservation queue management.
- Expand library analytics and reporting.
- Add more comprehensive automated testing.
- Improve accessibility and localization.
- Enhance mobile application performance.
- Introduce more advanced inventory management.
- Expand librarian permissions and administrative controls.

## Project Status

LIBRA is an academic full-stack software engineering project developed to demonstrate practical application development, database management, API integration, and cloud deployment.

The project includes a Flutter frontend, Java Spring Boot backend, and MySQL database, with separate web and backend hosting environments.

Some external integrations and demonstration features require further implementation before the system can be considered a fully production-ready library platform.

## License

This project is available for educational and demonstration purposes.

If the repository includes a LICENSE file, refer to that file for the applicable license terms.

## Author

Developed as a Software Engineering academic project.

GitHub Repository:

https://github.com/kimmenghong/LIBRA-Library-Management-System

---

<p align="center">
  <strong>LIBRA – Making Library Management Smarter and More Accessible.</strong>
</p>
