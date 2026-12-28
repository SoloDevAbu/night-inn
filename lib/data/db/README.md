# Database

Changing a table:

1. Edit the table and raise `schemaVersion` in `app_database.dart`.
2. Run `dart run build_runner build`, then `dart run drift_dev make-migrations`,
   then `dart format .`.
3. Write the new step in `migration`, using the generated steps, and fill in the
   generated migration test so that it checks real rows.

Once a version is on `main`, never edit its file in `schemas/`. Phones already
have it.
