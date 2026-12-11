# Employee password, HR notifications, and company announcement updates

## Employee creation
- The Add Employee form now requires an initial password (minimum 6 non-whitespace characters).
- The password field is obscured.
- The data repository stores SHA-256(UTF-8 password), matching the existing employee login hash convention.
- Editing an employee does not change their password.

## HR notifications
- The HR Notifications page shows only employee daily-permission request notifications.
- The request trigger creates one notification for the first active non-employee HR/admin user, with a NULL-recipient fallback only when no HR/admin user exists.
- Mark-all-read is scoped to HR daily-permission request notifications and does not mark employee announcements/performance notifications as read.

## Company announcements
- Added an Add announcement action on the HR Notifications page.
- Sending an announcement saves it as Published with audience `all` and inserts an `announcement` notification for each active employee account.

## Company holidays
- Add public holiday is available from the Holiday Requests page regardless of the selected tab.
- It continues to use the shared company `holidays` table.

## Run
Run `flutter pub get` after opening the project so the direct `crypto` dependency is resolved.
