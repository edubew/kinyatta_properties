# Project Decisions

## 1. One Rails app, not Rails + Next.js

**Context:** The project is being developed by a solo developer under a deadline. Using separate Rails and Next.js applications would introduce additional setup, hosting, deployment, and maintenance work.

**Options considered:** A single Rails application, or a Rails backend with a separate Next.js frontend.

**Decision:** Use one Rails application for both the backend and frontend, using Rails views and Hotwire where needed.

**Trade-offs:** This reduces costs by requiring only one web service to host, one deployment process to maintain, and fewer moving parts to manage. It also avoids having to learn Next.js under a tight deadline. The downside is losing the opportunity to practise Next.js and not having a ready-made API for a future mobile application. However, Rails can expose JSON endpoints later if a mobile app becomes necessary, making this a relatively small future cost.

## 2. Rails 8.1, not 7.2

**Context:** The machine had Rails 7.2.3 installed. The site will collect visitors' phone numbers, so it must run on a version that still receives security patches.

**Options considered:** Rails 7.2 (already installed), 8.0, and 8.1.

**Decision:** Use Rails 8.1.

**Trade-offs:** Newer conventions to learn. Rails 7.2's security support ended on 9 August 2026 and Rails 8.0's ended on 7 November 2026, which rules both out for a site that stores personal data. Rails 8.1 receives security fixes until 10 October 2027. That date is also a cost: the app will need an upgrade to a newer Rails version before then, and someone has to do and pay for that work.

**Sources (checked 26 November 2026):** [Ruby on Rails Maintenance Policy](https://rubyonrails.org/maintenance); [New Rails Releases and End of Support Announcement](https://rubyonrails.org/2025/10/29/new-rails-releases-and-end-of-support-announcement) (29 October 2025) for the Rails 7.2 date.

## 3. Dedicated PostgreSQL role, not the default superuser

**Context:** The application needs database access but does not need administrative privileges.

**Options considered:** Use the default `postgres` superuser, or create a dedicated role for the application.

**Decision:** Create a role named `kinyatta` with `LOGIN` and `CREATEDB` only. `CREATEDB` is needed because `bin/rails db:create` creates the development and test databases. The username and password are stored in the `PGUSER` and `PGPASSWORD` environment variables, which PostgreSQL's client library reads automatically, so `database.yml` contains no credentials. This covers local development. In production, the hosting provider will supply its own database user and connection URL.

**Trade-offs:** This follows least privilege. If the application is compromised or a bug runs a destructive query, the role cannot touch databases it does not own, create other roles, or change server settings. Keeping credentials in environment variables keeps them out of tracked files and allows different credentials per environment. The cost is setup on every new machine: the role must be created and both variables set before the app can connect, and anyone who clones the repository without doing this gets a connection error. The README needs a setup section that covers it.

## 4. Project outside OneDrive

**Context:** Working inside OneDrive caused file access conflicts and "file in use" errors on Windows.

**Options considered:** Keep the project in OneDrive, or move it to a local directory outside the synchronised folder.

**Decision:** Keep the working copy at `C:\dev\kinyatta_properties`, outside OneDrive. Back up the code by pushing to the private GitHub repository. Back up `config/master.key` in a password manager, never in OneDrive or any other synced folder. The old OneDrive copy has been deleted.

**Trade-offs:** Avoids synchronisation conflicts. The cost is that nothing backs up the project automatically any more: work that has not been pushed exists on one disk only, so push often. Code and secrets are backed up in different places on purpose. `credentials.yml.enc` is in the repository, and the key that decrypts it must never sit next to it.

## 5. Agent dashboard before the public site

**Context:** The client needs a tool he will use every day to manage listings, enquiries and follow-ups. A public site on its own looks good at the first presentation, but it goes stale if posting a listing is hard. A working tool he can try on his own phone during the presentation is more likely to win him over than mockups.

**Options considered:**

- Public site first: the most visible early result, but it would show sample listings with no way for the client to manage them, and the admin side would be squeezed in at the end.
- Dashboard first: builds the part the client uses daily, and gives the public site real data to display once it is built.
- Both together: splits the time across two halves, so neither would be finished enough to present.

**Decision:** Build the agent dashboard first, in this order: layout and navigation, overview, property management, enquiries, then listing requests, contacts and follow-ups, then polish. The first milestone is one complete workflow: the agent adds a property, publishes it, an enquiry arrives, and the agent sees it in the dashboard.

**Trade-offs:** There is little public-facing work to show early on. The first milestone still needs a minimal public listing page with an enquiry form, otherwise enquiries have nowhere to come from. The full public design (homepage, catalogue, listing details) waits until the dashboard workflow works.

**Status update (16 December 2026):** The initial dashboard-first sequence has served its purpose. The next delivery milestone prioritises the public-facing website and lead-generation journey. The admin workspace is being held stable unless a critical bug or security issue requires attention.

## 6. Agent access, account lifecycle and roles

**Context:** The owner oversees the entire operation, while agents manage their own listings and enquiries. Access must reflect these responsibilities

**Options Considered:** Shared access for all agents or restrict access to their own records. Delete accounts when no longer needed or deactivate them. Allow self-registration or let the owner manage agent accounts.

**Decision:**

- Agents see only their own listings and enquiries on them and the owner sees everything
- Every admin lookup starts from visible_to. Records belonging to another agent return 404, not 403, so their IDs cannot be used to probe for other agents' records.
- Deactivation destroys open sessions, and account status is checked on every request so access is revoked immediately.
- Deactivate accounts instead of deleting them. User#properties uses dependent: :restrict_with_error to prevent deletion while properties are associated with a user
- The owner cannot be deactivated
- Only the owner creates agent accounts. Roles are assigned by the application and cannot be set through the form
- No dedicated "My account" password-change page; the owner sets starting passwords for agents. A password-reset-by-email flow was subsequently implemented through `PasswordsController` and `PasswordsMailer`; production email delivery and reset-link host configuration still need verification.

**Trade-offs:** Deactivated agents' listings remain assigned to them until the owner reassigns them. This requires manual intervention but preserves historical records. Password management also remains the owner's responsibility. The missing password features are intentional omissions, not bugs.

## 7. Alerts for new enquiries

**Context:** The client wants to be told as soon as an enquiry arrives, by SMS and email and perhaps WhatsApp, because a slow reply loses leads. The app runs on Render's free tier, which blocks outbound SMTP, and no mail or SMS provider had been chosen. Payments and documents will need the same kind of alert later.

**Options considered:**

- Email and SMS only: quickest, but nothing is visible until a provider is set up, and there is no record of whether a message went out.
- A notification centre only: works with no setup, but does not reach someone who is not logged in.
- Both: an in-app alert for every recipient, plus email and SMS deliveries on top, each recorded.

**Decision:**

- Every alert is a `Notification` row for one person, shown in the app with a read state. Each email or SMS is a `NotificationDelivery` row that moves from pending to sent, failed (with the reason) or skipped (channel not set up, no phone number, hourly cap), so "did he get it?" always has an answer.
- The owner is alerted by email and SMS. The listing's agent is alerted by email only, because SMS costs money. Both are one line each in `Notifications::Settings`.
- Alerts are created by an `after_create_commit` callback on `Enquiry`, because enquiries are created in four places. The callback only queues a job, and a failure to queue is reported rather than shown to the visitor.
- Providers are Resend (email) and Africa's Talking (SMS), both called with `Net::HTTP` so no gem or `Gemfile.lock` change was needed. Each is one small class, so changing provider means replacing one file.
- Because the enquiry form is public, the text message never includes what the visitor wrote, the name in it is cut down to plain letters, digits, spaces, apostrophes and hyphens so no web address or short link can get through, and each person is capped at 60 emails and 20 texts an hour.
- A delivery is claimed by one worker at a time (a `claimed_at` hold that runs out after two minutes), so a duplicate job or a second process cannot send the same alert together. An unexpected error closes the delivery as failed and is reported, rather than leaving it pending. Trouble reaching the database is the exception: it says nothing about the alert, so the delivery stays pending to be picked up again.
- A delivery left pending for ten minutes shows as "delayed". The next new enquiry queues it again, and one older than a day is closed as failed instead of being sent late.
- Only the owner sees what a provider said when something fails. Agents see that it did not go through.
- Email counts as ready only when a way of sending is chosen and, for Resend, `MAIL_FROM` is set, because Resend refuses mail from an address it does not know.
- Visibility follows the rest of the app: a person sees only their own alerts, and only while they can still see the enquiry.

**Trade-offs:** Production uses Rails' in-process queue, so a retry waiting when the app restarts is lost. The delivery log shows it as delayed and the next enquiry picks it up (`notifications:retry_pending` does the same, but Render's free tier has no shell to run it), so recovery can be slow on a quiet day. Solid Queue would remove the problem. Jobs hold a database connection while the provider answers, so the HTTP timeouts are short (3 seconds to connect, 6 to read). A timeout leaves it unknown whether the provider acted, so a retry can very rarely send twice; losing an alert was judged worse than a duplicate. The hourly cap counts every alert, so a burst of junk enquiries can use up the owner's allowance and a real enquiry in the same hour then reaches the app and email only; skipped texts are not sent later. Resend only sends from a verified address or domain, which needs DNS access. WhatsApp needs a Meta-approved business account and message templates, so it is not built. Channel and status values are checked in the models, not by database constraints.
