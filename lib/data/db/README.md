# Database

Changing a table:

1. Edit the table and raise `schemaVersion` in `app_database.dart`.
2. Run `tool/generate_database.sh`. CI fails if you forget.
3. Write the new step in `migration`, using the generated steps, and fill in the
   generated migration test so that it checks real rows.

`lib/app/recovery/game_files.dart` keeps a copy of the whole database for when it
breaks. If a new table or column holds something that the user can delete for
good, as `sound_clips` does, empty it there too.

Once a version is on `main`, never edit its file in `schemas/`. Phones already
have it.
