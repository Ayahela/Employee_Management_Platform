# Leave approval FormatException fix

The leave request table in some existing Turso databases declares `request_id` as `SERIAL` without an SQLite `INTEGER PRIMARY KEY`. In SQLite that does not guarantee an automatically assigned key, so older rows can have `request_id = NULL`. The previous UI mapper converted that value to the string `"null"`, and the approval handler later called `int.parse("null")`, causing `FormatException: null`.

## Change made

- The leave repository now selects `rowid AS storage_row_id` and uses that stable SQLite row identifier for list actions.
- New leave requests omit the unreliable `request_id` column and receive an SQLite-generated rowid.
- Approve, reject, and day-count updates target `rowid`.
- Invalid or stale row identifiers now produce readable state errors instead of `FormatException`.
- Existing request rows and values are not deleted or rewritten.

No additional SQL migration is required for this fix. The existing repository schema helper continues to add its leave date/day columns when absent.

## Validation

The SQL pattern was tested locally against SQLite with `request_id SERIAL` and an existing row whose `request_id` was NULL. Reading the `rowid`, inserting a new request with `RETURNING rowid`, and updating its status by rowid all succeeded.

Flutter SDK was not available in the build environment, so run `flutter analyze` and test Approve/Reject in the app after extracting this ZIP.
