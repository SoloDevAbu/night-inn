# What the owner needs to provide

Nothing here stops development. Until an item arrives, the app uses a fake.
Never paste a key into the repo, an issue or a pull request. There are two
places for keys on GitHub:

- The upload key goes in the environment `release`, and nowhere else, because
  every branch can read the other place. [RELEASE.md](RELEASE.md#make-the-upload-key-once)
  has the steps.
- The public keys that are built into the app go in
  [Settings, Secrets and variables, Actions](https://github.com/SoloDevAbu/night-inn/settings/secrets/actions),
  under Repository secrets.

Go through the sections in order. Before all of them, install the app and try
the first checks in [REPORT.md](REPORT.md#2-what-needs-a-real-phone).

## 1. A signed app

Enough for updates that keep the inn. The first row is optional.

| Item | Needed for | Until then | Status |
| --- | --- | --- | --- |
| Protect `main`: under [Settings, Rules](https://github.com/SoloDevAbu/night-inn/settings/rules), add a branch ruleset for the default branch that requires a pull request (0 approvals), requires the `CI OK` status check with branches up to date, and blocks force pushes | Making GitHub refuse a merge that has not passed CI. Our tools may not change repository settings | Whoever merges checks `CI OK` by hand | Open |
| Android upload key: a keystore and its password, as the secrets `UPLOAD_KEYSTORE_BASE64` and `UPLOAD_KEYSTORE_PASSWORD` in a GitHub environment named `release`. [RELEASE.md](RELEASE.md#make-the-upload-key-once) has each step, about 15 minutes | Publishing, and installing a new version over an older one | Builds are signed with a throwaway key that changes with each build, so uninstall the old APK before installing a new one, which erases its data. Google Play refuses the CI builds, and files with `test-key` in their name must not be uploaded | Open |

## 2. The server

In this order, because each row needs the one before it. After it, run the
Release workflow again. A missing key only turns its feature off.

| Item | Needed for | Until then | Status |
| --- | --- | --- | --- |
| A [Supabase](https://supabase.com/dashboard) project. The free plan is enough for trying it, but Supabase [pauses free projects](https://supabase.com/docs/guides/platform/free-project-pausing) that are hardly used for a week, so take a paid plan before real players come | Accounts, backup, friends, shared inns, group challenges and AI stories | The app keeps everything on the phone and says so. The backend is tested on a local copy of Supabase | Open |
| An email (SMTP) service, entered in that project under [Authentication, SMTP](https://supabase.com/dashboard/project/_/auth/smtp). Do this before the next row. A new free project [cannot change its emails](https://supabase.com/changelog/46599-changes-to-email-template-customisation-on-free-tier) without it, and the app needs an email of ours with a 6-digit code. Supabase's own sender also writes only to members of your team. Look at the limit of emails per hour there too, and raise it if needed | Signing in with an email | Local tests catch the emails | Open |
| Fill the project, in a copy of this repo: `supabase link`, `supabase db push` and `supabase config push`. Then look in the dashboard under Authentication: your email service must still be on, and the templates must show a code and not a link | The same as the project itself | The same | Open |
| The project's address and publishable key as the [repository secrets](https://github.com/SoloDevAbu/night-inn/settings/secrets/actions) `SUPABASE_URL` and `SUPABASE_PUBLISHABLE_KEY`. The secret key never goes into the app | Turning all of this on in the next release build | `flutter run --dart-define=FAKE_BACKEND=true` shows the screens, with the code 123456 | Open |
| In the Supabase dashboard under Authentication, Audit Logs, turn off "Write audit logs to the database" | Keeping emails out of a log that nobody needs | The server deletes these entries after 30 days | Open |
| A Claude API key from the [Claude Console](https://platform.claude.com/settings/keys), with a monthly spend limit set there. After the Supabase project exists: open its [JWT signing keys](https://supabase.com/dashboard/project/_/settings/jwt). If the current key is the legacy `HS256` one, use Migrate JWT secret and then Rotate keys to get an `ES256` key, because the function refuses every user otherwise. Run `supabase functions deploy morning_story`, then enter the key as `ANTHROPIC_API_KEY` in the Supabase dashboard under Edge Functions, Secrets. Never put it in the app | Morning stories written by AI. The limit of 200 stories a day for all users together keeps the cost under about $9 a day, and usually far lower. Change it with the secret `MORNING_STORY_DAILY_LIMIT`. Setting `MORNING_STORY_MODEL` to `claude-haiku-5-5` costs about 40 times less, but the writing has not been compared | Prewritten stories. Tests use a stand-in for the AI, so no real AI story has been read yet | Open |

## 3. Usage counts and crash reports

Optional, at any time.

| Item | Needed for | Until then | Status |
| --- | --- | --- | --- |
| PostHog project token and host (`POSTHOG_KEY`, `POSTHOG_HOST`), from a free project in the EU region. In its settings, choose to discard client IP data. Add both as repository secrets | Seeing which features people use | Events go nowhere | Open |
| Sentry DSN (`SENTRY_DSN`), from a free Flutter project. Under Security & Privacy, turn on "Prevent Storing of IP Addresses". Add it as a repository secret | Receiving crash reports | Reports go nowhere | Open |

## 4. Google Play and the shop

Google allows products only once a build is uploaded.
[RELEASE.md](RELEASE.md#the-first-time-on-google-play) has the steps from the
account to the store. RevenueCat's key needs another Release run and another
upload.

| Item | Needed for | Until then | Status |
| --- | --- | --- | --- |
| A [Google Play developer account](https://play.google.com/console/signup), which costs a one-time fee and checks your identity. A personal account made after 13 November 2023 must also run a closed test with at least 12 testers for 14 days in a row before the app can go public | Publishing on Google Play | Install the APK from GitHub by hand | Open |
| Subscriptions in the Play Console, for which the app has to be uploaded to a test track first and a payments profile is needed. Under Monetize with Play, Subscriptions, create `plus_monthly` with an auto-renewing base plan `monthly`, and `plus_yearly` with a base plan `yearly`. Choose the prices, turn on a grace period, and add to each plan an offer for new customers with a free phase, such as 7 days | Real prices, free trials and payments | Debug builds have a pretend shop where nobody pays. Release builds say that Plus is not for sale yet | Open |
| A [RevenueCat](https://app.revenuecat.com) project (free up to a monthly income limit, see its pricing page) with a Play Store app for `com.solodevabu.nightinn`, connected to Google Play with the [service credentials](https://www.revenuecat.com/docs/service-credentials/creating-play-service-credentials) it asks for. In it, make an entitlement `plus`, import both products and attach them to it, and put both in the default offering. Keep the restore behavior "Transfer to new App User ID". Add the public Android key, which starts with `goog_`, as the repository secret `REVENUECAT_ANDROID_KEY` | Buying and restoring Plus in the app | The same pretend shop | Open |
| Decoration packs, once the app is on a test track and the RevenueCat project exists. In the Play Console under Monetize with Play, One-time products, create `pack_midnight_library`, `pack_phantom_carnival` and `pack_moonlit_greenhouse`, choose the prices and activate them. Import them into RevenueCat as **non-consumable** products. They need no entitlement and no offering. Never rename or delete one that somebody has bought. Also connect Google's [server notifications](https://www.revenuecat.com/docs/platform-resources/server-notifications) to RevenueCat, which otherwise may not hear of refunds | Selling the packs | The same pretend shop, where every pack costs $2.99. Release builds without the key hide the packs in the shop | Open |
| After the Supabase project exists: run `supabase functions deploy revenuecat_webhook`. In RevenueCat under Integrations, Webhooks, add `https://<project>.supabase.co/functions/v1/revenuecat_webhook` with signing turned on. In the Supabase dashboard under Edge Functions, Secrets, enter its signing secret as `REVENUECAT_WEBHOOK_SECRET` and a secret RevenueCat API key (v1) as `REVENUECAT_SECRET_KEY`. Neither goes into the app | Telling our server who has Plus | Tests use a stand-in for RevenueCat. The app itself does not need this | Open |

## 5. Before the app is public

| Item | Needed for | Until then | Status |
| --- | --- | --- | --- |
| The privacy policy at a public address. GitHub's page of [docs/PRIVACY.md](PRIVACY.md) works while the repo is public, or use a page of your own with the same text. Read it first, since you are the one who promises it. Enter the address in the Play Console under App content, Privacy policy, and use it for Health Connect too | Publishing on Google Play | The app shows the policy itself, under Settings | Open |
| An email address for users on the page of the app in Google Play, and someone who answers there. The policy sends questions and requests to delete data to it. Deleting a RevenueCat record is done by hand in its dashboard | Publishing on Google Play | Nothing is blocked before publishing | Open |
| A web address where people can ask to have their account deleted without the app, for the data safety form. A short page that names Night Inn, says to write to the email address above, and says what is deleted is enough | Google's rule for apps with accounts | The app deletes the account itself | Open |
| Someone who looks at reports about bad names, harassment and stories by the AI, once those are live. They are in the Supabase dashboard, and `supabase/README.md` says what to do under Friends and Reports about stories | Google Play's rules for content that users show each other | Reports are only stored. Users can block each other themselves | Open |
| The page of the app in Google Play: a description that names usage access and drawing over other apps, screenshots, an icon of 512 by 512 pixels, a feature graphic, and the content rating questionnaire. The app and its icon exist, but nobody has made these texts and pictures yet | Publishing on Google Play | Nothing is blocked before publishing | Open |
| The data safety form and every declaration under App content: health apps, usage access, exact alarms, full-screen notifications, the four foreground services with a short video each, audience, content by users and content by AI. The answers are ready in [SECURITY.md](SECURITY.md#answers-for-the-play-console) and [RELEASE.md](RELEASE.md#what-google-play-asks-about). Compare them with the forms, because Google's help pages could not be opened when they were written | Publishing on Google Play | Nothing is blocked before publishing. Health Connect works in builds installed by hand | Open |

## Done

| Item | Needed for | Until then | Status |
| --- | --- | --- | --- |
| The app id `com.solodevabu.nightinn` | Permanent once the app is first published | Used in every build | Approved on 28 December 2026 |
