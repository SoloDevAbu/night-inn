# Night Inn

Read `docs/CODING_RULES.md` before writing code and `docs/PLAN.md` to find your
task, what it depends on and which files it owns. Stay inside those files.

Before pushing: `dart format . && flutter analyze && flutter test test packages/*/test`

After changing `packages/ni_*/pigeons/messages.dart`, run `packages/generate.sh`.
After changing a table in `lib/data/db/tables/`, follow `lib/data/db/README.md`.

Update golden images with `flutter test --update-goldens`, look at every changed
image, and commit it only if the change is intended.
