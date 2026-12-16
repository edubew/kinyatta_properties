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
