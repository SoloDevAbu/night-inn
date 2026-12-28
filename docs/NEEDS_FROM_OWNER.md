# What the owner needs to provide

Nothing here stops development. Until an item arrives, the app uses a fake.
Never paste a key into the repo, an issue or a pull request. CI keys go in GitHub
under Settings, Secrets and variables, Actions.

| Item | Needed for | Until then | Status |
| --- | --- | --- | --- |
| Confirm the app id `com.solodevabu.nightinn` | Permanent once the app is first published | Used as is | Open |
| Android upload key (keystore and passwords) | Installing updates over older builds, and publishing | Builds are signed with a throwaway debug key. Each CI build may have a different one, so uninstall the old APK before installing a new one, which erases its data | Open |
| Protect `main`: under [Settings, Rules](https://github.com/SoloDevAbu/night-inn/settings/rules), add a branch ruleset for the default branch that requires a pull request (0 approvals), requires the `CI OK` status check with branches up to date, and blocks force pushes | Making GitHub refuse a merge that has not passed CI. Our tools may not change repository settings | Whoever merges checks `CI OK` by hand | Open |
| Declarations in the Play Console, under App content: exact alarms, full-screen notifications, and the "system exempted" and "media playback" foreground services. The reason for all is that users set a wake-up alarm in the app | Google accepting the alarm when the app is published | Nothing is missing before publishing | Open |
| Declare the `mediaPlayback` foreground service in Play Console, under App content: Night Inn plays rain and fireplace sounds that the user starts, also with the screen off | Publishing on Google Play | Nothing is blocked before publishing | Open |
| PostHog project token and host (`POSTHOG_KEY`, `POSTHOG_HOST`), from a free project in the EU region. In its settings, choose to discard client IP data | Seeing which features people use | Events go nowhere | Open |
| Sentry DSN (`SENTRY_DSN`), from a free Flutter project. Under Security & Privacy, turn on "Prevent Storing of IP Addresses" | Receiving crash reports | Reports go nowhere | Open |
| A [Supabase](https://supabase.com/dashboard) project (the free plan is enough to start). Then, in this repo: `supabase link`, `supabase db push` and `supabase config push`. Give the project URL and the publishable key to the build. The secret key never goes into the app | Accounts, backup, friends, shared inns and group challenges on real phones | The backend is tested on a local database, and the app runs without it | Open |
| An email (SMTP) service, entered in the Supabase dashboard under Authentication | Sign-up emails to users. Supabase's built-in sender is only for testing | Local tests catch the emails | Open |
| The address and publishable key of that Supabase project as `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`, given to the build with `--dart-define` | Turning on accounts and backup in the app | The account row says that the inn is kept on the phone only. `flutter run --dart-define=FAKE_BACKEND=true` shows the screens, with the code 123456 | Open |
