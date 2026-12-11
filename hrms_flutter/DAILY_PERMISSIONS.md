# Daily Permissions

## Navigation

- The existing Leave Management page remains the same and is named **Holiday Requests**.
- **Daily Permissions** is a separate top-level sidebar page; it is not nested under Holiday Requests.

## Request flow

1. Select the employee, requested departure time, and reason.
2. There is no date picker: the app automatically records the request for the current day.
3. The request is saved in the existing `early_departure_requests` table as `Pending`.
4. Active HR accounts receive a `leave` notification.
5. HR can Approve or Reject the request from Daily Permissions.
6. The employee record receives a notification with the decision.

The current HRMS app does not establish an authenticated employee self-service session, so the HR-side form selects the employee from the active employee list. The database schema is reused; no additional table or migration is required.

Requests from previous months are retained through day 1 and deleted on or after day 2 of the new month when the app next opens or a new daily permission is submitted.
