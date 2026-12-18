# Design crosswalk

The reference is the final gold/navy LIBRA Mobile App, not the earlier blue Libra file. The uploaded PDFs include repeated exports for Notifications Empty, My Reviews, My Reservations, My Profile, My Events, and Forgot Password. Device chrome and dates/records come from the platform or live data rather than the static samples. The following routes use shared Flutter components instead of stored screenshots.

| Area | Implemented views and states |
|---|---|
| Sign-in and account | Welcome, Login, Sign Up, Forgot Password, recovery availability/Check Your Email, Change Password, Password Updated, Profile, Edit Profile, Settings |
| Explore and lending | Home, Explore, Book Details, Borrow Confirmation, Borrow Request Success, My Books, Return Confirmation, Return Request Success, Reading History, Saved Books |
| Reservations | Book Reservation, Reservation Success, My Reservations, Cancel Reservation, Reservation Cancelled, Book Pickup, Pickup QR Card |
| Reviews | Reviews & Ratings, Write a Review, Edit Review, Review Submitted, My Reviews, Delete Review Confirmation, Review Deleted |
| Events | Events & News, Event Details, Registration, Registration Success, My Events, Registered Event Details, Cancel Event Registration, Event Cancellation Success, Digital Event Ticket, Share Event Ticket |
| Notifications and support | Notifications, Empty Notifications, Library Rules, Help & Support, Contact Support, Support Message Success |
| Locations | Library Locations, Branch Details, illustrative Directions |
| Fine preview | Overdue & Fines, ABA KHQR preview, Payment Verification preview, simulated success, sample receipt, session payment history |
| Librarian | Dashboard, Book Management, Add/Edit/Archive, Borrow and Return Request Queue |

The six missing visual references (Sign Up, Settings, Support Message Success, Saved Books, Reviews & Ratings, Review Submitted) were rebuilt with the same design tokens. The supplied Forgot/Reset Password states inform the UI, but the build does not report reset success or claim email was sent when no provider is configured. There is no fake successful payment, scan, or external registration.
