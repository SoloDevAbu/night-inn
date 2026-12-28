# What the owner needs to provide

Nothing here stops development. Until an item arrives, the app uses a fake.
Never paste a key into the repo, an issue or a pull request. CI keys go in GitHub
under Settings, Secrets and variables, Actions.

| Item | Needed for | Until then | Status |
| --- | --- | --- | --- |
| Confirm the app id `com.solodevabu.nightinn` | Permanent once the app is first published | Used as is | Open |
| Android upload key (keystore and passwords) | Installing updates over older builds, and publishing | Builds are signed with a throwaway debug key. Each CI build may have a different one, so uninstall the old APK before installing a new one, which erases its data | Open |
| Protect `main`: under [Settings, Rules](https://github.com/SoloDevAbu/night-inn/settings/rules), add a branch ruleset for the default branch that requires a pull request (0 approvals), requires the `CI OK` status check with branches up to date, and blocks force pushes | Making GitHub refuse a merge that has not passed CI. Our tools may not change repository settings | Whoever merges checks `CI OK` by hand | Open |
| PostHog project token and host (`POSTHOG_KEY`, `POSTHOG_HOST`), from a free project in the EU region. In its settings, choose to discard client IP data | Seeing which features people use | Events go nowhere | Open |
| Sentry DSN (`SENTRY_DSN`), from a free Flutter project. Under Security & Privacy, turn on "Prevent Storing of IP Addresses" | Receiving crash reports | Reports go nowhere | Open |
