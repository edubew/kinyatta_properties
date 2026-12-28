# Leuk Properties

A Rails-based property platform for discovering homes, apartments and land, sending buyer enquiries, and submitting properties for sale or rent. The application also includes a private workspace for the owner and agents to manage listings, enquiries, contacts, follow-ups and property-owner submissions.

The project is built as one Rails application. Public pages and the private admin workspace share the same Rails backend, database and deployment.

> **Current delivery priority:** the admin workspace provides the operational foundation and is being held stable for now. The next development milestone prioritises the public-facing experience because that is the part prospective clients will see and use to generate leads. The public catalogue and property-detail flows exist, but their visual design and conversion experience are still being developed.

## Contents

- [Product areas](#product-areas)
- [Current functionality](#current-functionality)
- [Roles and access rules](#roles-and-access-rules)
- [Technology](#technology)
- [Requirements](#requirements)
- [Local setup on Windows](#local-setup-on-windows)
- [Running the application](#running-the-application)
- [Tests and code quality](#tests-and-code-quality)
- [Assets and stylesheets](#assets-and-stylesheets)
- [Environment variables](#environment-variables)
- [Deployment](#deployment)
- [Project structure](#project-structure)
- [Known follow-up work](#known-follow-up-work)
- [Project decisions](#project-decisions)

## Product areas

### Public website

The public website is intended for people looking to buy or rent property in Nairobi and its environs, and for property owners who want the agency to handle their property listing.

Public routes currently include:

- `/` — published property catalogue.
- `/properties/:id` — property details, photos, property facts, agent contact actions and enquiry form.
- `/listing_requests/new` — property-owner submission form.

A successful buyer enquiry is attached to the property it concerns. A public listing request is stored separately and begins with `pending` status.

### Private admin workspace

The admin workspace is available after authentication. It includes:

- **Overview:** listing counts, enquiry pipeline, recent enquiries, recently updated listings, published inventory and recent listing requests.
- **Listings:** create, view, edit, publish, archive and manage property photos.
- **Enquiries:** review buyer enquiries, update their status, and link them to contacts.
- **Listing Requests:** review owner submissions, assign them to active agents, record internal notes and convert an assigned request into a draft property.
- **Contacts:** maintain buyer and seller contact records.
- **Follow-ups:** schedule, review and complete follow-up tasks.
- **Agents:** owner-managed agent accounts, including deactivation and reactivation.

The admin workspace is an operational tool. The public website remains the primary client-facing deliverable for the next milestone.

## Current functionality

### Properties

Properties support these types:

- House
- Apartment
- Land

Each property has a purpose (`sale` or `rent`) and a status (`draft`, `published` or `archived`). A property must have a title and location. Land listings require land size and a land-size unit. Home-specific and land-specific fields are cleared when the property type changes so that unrelated attributes are not retained.

Property photos are managed through Active Storage. JPEG, PNG and WebP uploads are accepted. A chosen cover photo is displayed first.

Public visitors can only see published properties. Admin property access is scoped to the current user.

### Enquiries

Visitors can enquire about a published property. The form collects a name and phone number, with optional email and message. Enquiries begin as `pending` (labelled **New**) and can move through `contacted` to `closed`.

Public enquiry submissions are rate-limited. The controller accepts only the customer-provided fields; the property association comes from the property route.

### Notifications

When an enquiry arrives (from either enquiry form or the assistant), the owner and, for an enquiry on a listing, that listing's agent are alerted.

- **In the app (always on):** a Notifications page with an unread count in the sidebar. Opening the enquiry marks the alert as read. A person sees only their own alerts, and an agent stops seeing an alert if the listing is reassigned.
- **Email:** the owner and the agent. Needs `RESEND_API_KEY` and `MAIL_FROM` (Render's free tier blocks SMTP, so mail goes over Resend's HTTP API).
- **Text message:** the owner only, through Africa's Talking. Needs `AT_USERNAME` and `AT_API_KEY`. The text carries the name (reduced to plain letters, digits, spaces, apostrophes and hyphens), the phone number and what they asked about, never their message.

Every email and text has a delivery record (sent, failed with the reason, or skipped because the channel is not set up). The owner sees the state of each channel on the Notifications page and who was told about an enquiry on the enquiry page. Each person is capped at 60 emails and 20 texts an hour so a flood of form submissions cannot run up the bill. WhatsApp is not built.

Alerts are sent by background jobs. Production currently uses Rails' in-process queue, so a job waiting to retry is lost if the app restarts. A delivery left pending for more than ten minutes shows as delayed, and it is queued again the next time an enquiry arrives (one pending for more than a day is closed as failed instead of being sent late). Where there is a shell, `bin/rails notifications:retry_pending` does the same on demand; Render's free tier has none. A delivery is held by one worker at a time, so a retry and a restart cannot send the same text twice together. A durable queue (Solid Queue) is the longer-term fix.

To check a new setup end to end, send an enquiry through the public contact form and watch the Notifications page.

### Listing requests

Property owners can submit their contact details and property information, including type, purpose, location, expected price and additional details. Submissions begin as `pending` (labelled **New**).

Public submissions cannot set the assigned agent, internal notes, linked property or administrative status. The owner can assign a request to an active agent. An assigned request can be converted into a draft property and linked back to the original request. Conversion is performed in a database transaction so the property and request status are kept consistent.

### Contacts and follow-ups

Contacts are assigned to an agent and categorised as buyer, seller or both. Phone numbers are normalised, including common Kenyan mobile formats. Follow-ups belong to contacts and may optionally be associated with an enquiry. Follow-ups have pending and completed states, with overdue and upcoming scopes.

### Authentication and agent accounts

The application uses Rails authentication with password-based sessions. Sessions are associated with users, stored in the database and referenced by a signed, HTTP-only cookie. Deactivated users cannot resume an existing session; deactivation also destroys their sessions.

The owner creates agent accounts. Roles are assigned by the application rather than accepted from the agent form. The owner account cannot be deactivated.

Password reset controller, views and mailer are present. Reset emails use the same mail setup as notifications (`RESEND_API_KEY`, `MAIL_FROM`, `APP_HOST`), so verify one real reset email in production before relying on it.

## Roles and access rules

There are two roles:

- **Owner:** can see all listings, enquiries, contacts, follow-ups and listing requests, and can manage agents.
- **Agent:** can see their own listings and enquiries on those listings, contacts assigned to them, follow-ups belonging to their contacts, and listing requests assigned to them. Agents cannot manage agent accounts or assign listing requests to other agents.

Admin record lookups are scoped through the relevant `visible_to` scope. Records outside an agent's scope should return not found rather than disclose that another user's record exists.

Properties, contacts and assigned listing requests restrict user deletion while dependent records remain. The intended account lifecycle is deactivation rather than deletion.

## Technology

| Layer                    | Technology                                                                   |
| ------------------------ | ---------------------------------------------------------------------------- |
| Language                 | Ruby 3.4.13                                                                  |
| Web framework            | Ruby on Rails 8.1.4.1                                                        |
| Database                 | PostgreSQL                                                                   |
| Web server               | Puma                                                                         |
| Asset pipeline           | Propshaft                                                                    |
| CSS                      | Dart Sass via `dartsass-rails`                                               |
| JavaScript               | Import Maps, Turbo and Stimulus                                              |
| Authentication           | Rails password/session implementation with `bcrypt`                          |
| File uploads             | Active Storage                                                               |
| Production image storage | Cloudinary                                                                   |
| Tests                    | Rails Minitest; Capybara/Selenium dependencies are included for system tests |
| Code style               | RuboCop Rails Omakase                                                        |

Versions are pinned by `.ruby-version`, `Gemfile` and `Gemfile.lock`.

## Requirements

For local development, install:

1. Ruby **3.4.13**.
2. Bundler compatible with the installed Ruby.
3. PostgreSQL.
4. Git.
5. The platform dependencies required by image processing. On Linux/CI, `libvips` is installed for image processing and Active Storage variants.

The repository is developed on Windows as well as deployed to a Linux hosting environment. The commands below use PowerShell.

## Local setup on Windows

Run commands from the project directory, for example:

```powershell
cd C:\dev\kinyatta_properties
```

### 1. Install gems

```powershell
bundle install
```

### 2. Create the local PostgreSQL role

The project decision is to use a dedicated PostgreSQL role named `kinyatta` rather than the PostgreSQL superuser. The role needs `LOGIN` and `CREATEDB` for local development and test database creation.

Connect to PostgreSQL as an administrator:

```powershell
psql -U postgres -h localhost -d postgres
```

Then create the role and set its password interactively:

```sql
CREATE ROLE kinyatta WITH LOGIN CREATEDB;
\password kinyatta
```

Exit `psql`:

```sql
\q
```

Set the connection variables in the PowerShell session that will run Rails. Use the password you just created; do not put it in a tracked file:

```powershell
$env:PGUSER = "kinyatta"
$env:PGPASSWORD = "your-local-postgres-password"
$env:PGHOST = "localhost"
$env:PGPORT = "5432"
```

`config/database.yml` defines the local database names as `kinyatta_properties_development` and `kinyatta_properties_test`. PostgreSQL/libpq reads `PGUSER` and `PGPASSWORD` from the environment.

### 3. Prepare the databases

```powershell
ruby bin/rails db:prepare
```

### 4. Create the owner account (optional for public-site-only work)

The seed creates the initial owner only when `OWNER_EMAIL` is set. It does not reset an existing owner's password on later seed runs. Set the values in the same PowerShell session:

```powershell
$env:OWNER_NAME = "Property Owner"
$env:OWNER_EMAIL = "owner@example.com"
$env:OWNER_PHONE = "0712345678"
$env:OWNER_PASSWORD = "replace-with-a-long-password"
ruby bin/rails db:seed
```

The password must meet the application's minimum length validation. These values are local development credentials; never commit real credentials.

An interactive owner-creation task is also available after setting `OWNER_NAME`, `OWNER_EMAIL` and `OWNER_PHONE`:

```powershell
ruby bin/rails users:create_owner
```

### 5. Start the app

In one PowerShell terminal:

```powershell
ruby bin/rails server
```

In a second terminal, start the Dart Sass watcher:

```powershell
ruby bin/rails dartsass:watch
```

Open [http://localhost:3000](http://localhost:3000).

The repository also contains `bin/dev` and `Procfile.dev` for a Foreman-based development process. On Windows, running the Rails server and Sass watcher in separate PowerShell terminals is a straightforward alternative.

## Tests and code quality

Run the full Rails test suite:

```powershell
ruby bin/rails test
```

Run RuboCop:

```powershell
bundle exec rubocop
```

Check whitespace errors before committing:

```powershell
git diff --check
```

Compile production-style assets locally:

```powershell
ruby bin/rails assets:precompile
```

When using development asset precompilation, Rails may warn that existing files under `public/assets` can take precedence over changed assets. For local visual checks, restart the server and hard-refresh the browser; if stale precompiled assets are interfering, remove the generated `public/assets` output locally and restart. Do not delete tracked source files.

## Assets and stylesheets

`app/assets/stylesheets/application.scss` is the Sass entry point and should contain imports only. Styles are organised into partials:

```text
app/assets/stylesheets/
├── application.scss
├── _tokens.scss
├── auth/
│   └── _forms.scss
├── public/
│   ├── _layouts.scss
│   └── _listing_request.scss
├── admin/
│   ├── _layout.scss
│   ├── _components.scss
│   ├── _dashboard.scss
│   ├── _properties.scss
│   ├── _crm.scss
│   └── _listing_requests.scss
└── shared/
    └── _property-media.scss
```

Use the existing partial that owns a component when adding styles. Keep `application.scss` as an import manifest; do not append page-specific rules to it. Shared design tokens are in `_tokens.scss`.

The current admin palette uses charcoal green (`#2d3536`), rust (`#a6533c`) and warm cream (`#f3efe8`). The public-facing visual treatment is the next design priority and is intended to use a darker interpretation of those same three brand colours.

## Environment variables

| Variable           | Purpose                                                                                                                                                                        | Required where                                           |
| ------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ | -------------------------------------------------------- |
| `PGUSER`           | Local PostgreSQL role                                                                                                                                                          | Local development when using the dedicated role          |
| `PGPASSWORD`       | Password for the local PostgreSQL role                                                                                                                                         | Local development when using password authentication     |
| `PGHOST`           | Local PostgreSQL host, usually `localhost` on Windows                                                                                                                          | Local development                                        |
| `PGPORT`           | PostgreSQL port, usually `5432`                                                                                                                                                | Local development if not using the default               |
| `DATABASE_URL`     | Production database connection string                                                                                                                                          | Render supplies this from the Render PostgreSQL database |
| `RAILS_MASTER_KEY` | Decrypts Rails credentials                                                                                                                                                     | Production                                               |
| `CLOUDINARY_URL`   | Cloudinary connection for production Active Storage                                                                                                                            | Production                                               |
| `OWNER_EMAIL`      | Initial owner email used by seeds                                                                                                                                              | Initial production setup / local seeding                 |
| `OWNER_NAME`       | Initial owner name used by seeds                                                                                                                                               | Initial production setup / local seeding                 |
| `OWNER_PHONE`      | Initial owner phone used by seeds                                                                                                                                              | Initial production setup / local seeding                 |
| `PUBLIC_PHONE`     | Agency phone number shown in the site header and footer, for example `+254 712 345 678`. Leave blank to show an Enquire button instead                                         | Production                                               |
| `OWNER_PASSWORD`   | Initial owner password used by seeds                                                                                                                                           | Initial production setup / local seeding                 |
| `APP_HOST`         | The address the site is served from, for example `leuk-properties.onrender.com`. Used for links in emails and text messages. Falls back to Render's `RENDER_EXTERNAL_HOSTNAME` | Production                                               |
| `RESEND_API_KEY`   | Turns on sending email through Resend. Without it no email is sent and alerts say "Email is not set up yet"                                                                    | Production                                               |
| `MAIL_FROM`        | Sender shown on emails, for example `LEUK Properties <alerts@your-domain>`. Must be an address Resend has verified                                                             | Production, with `RESEND_API_KEY`                        |
| `AT_USERNAME`      | Africa's Talking username (`sandbox` for their test environment)                                                                                                               | Production, to send text messages                        |
| `AT_API_KEY`       | Africa's Talking API key                                                                                                                                                       | Production, to send text messages                        |
| `AT_SENDER_ID`     | Optional registered sender name for texts. Leave blank to use their default                                                                                                    | Optional                                                 |
| `AT_SANDBOX`       | Set to `true` to use Africa's Talking's sandbox, where nothing reaches a real phone. Not in `render.yaml`; add it by hand in Render while testing                              | Optional, while testing                                  |
| `PORT`             | Web server port                                                                                                                                                                | Render sets this to `10000` in `render.yaml`             |
| `WEB_CONCURRENCY`  | Puma worker count                                                                                                                                                              | Render sets this to `2` in `render.yaml`                 |

Do not commit `.env` files, passwords, API credentials, `config/master.key` or other secrets. `config/credentials.yml.enc` may be committed; its decryption key must be stored separately and securely.

## Deployment

The repository includes `render.yaml` for Render Blueprint deployment. It defines:

- A PostgreSQL database named `leuk-db`.
- A Ruby web service named `leuk-properties`.
- A build command of `bash bin/render-build.sh`.
- A health check at `/up`.
- Production Active Storage using Cloudinary.

The build script runs:

```bash
bundle install
bin/rails assets:precompile
bin/rails assets:clean
bin/rails db:migrate
bin/rails db:seed
```

Configure the secret environment variables in Render, including `RAILS_MASTER_KEY`, `CLOUDINARY_URL` and the `OWNER_*` values needed for initial owner creation. Render provides `DATABASE_URL` from the configured database.

The Render service's connected deployment branch is configured in the Render dashboard, not in the current `render.yaml`. Before deploying, check **Settings → Build & Deploy** and verify the branch and deployed commit in the service's Events/deploy history. Do not assume that pushing a feature branch automatically deploys that branch.

Production forces SSL. Uploaded property photos are stored through Cloudinary; local development uses disk storage and tests use the test storage service.

**Email delivery needs a production check:** the password-reset controller enqueues `PasswordsMailer.reset`, but production SMTP/provider settings and the real host in `config.action_mailer.default_url_options` must be configured before password-reset emails can be relied on.

## Project structure

```text
app/
├── controllers/
│   ├── admin/             # Private dashboard and management workflows
│   └── ...                # Public catalogue, enquiries, submissions, sessions
├── models/                # Users, properties, enquiries, contacts, follow-ups
├── views/
│   ├── admin/             # Admin workspace screens and shared icon partial
│   ├── properties/       # Public catalogue and property details
│   ├── listing_requests/ # Public property-owner submission
│   ├── sessions/         # Sign-in
│   └── passwords/        # Password reset screens
└── assets/stylesheets/   # Sass tokens and organised stylesheet partials

config/
├── routes.rb
├── database.yml
├── storage.yml
└── environments/

db/
├── migrate/               # Database schema changes
├── schema.rb
└── seeds.rb               # Initial owner account, configured via environment

test/
├── controllers/           # Request, access-control and rendering tests
├── models/                # Model validation and scoping tests
└── fixtures/              # Test records
```

See [DECISIONS.md](DECISIONS.md) for the architectural and product decisions recorded during development.

## Known follow-up work

The following work is intentionally not part of the current admin freeze:

1. **Public website visual design:** redesign the catalogue, property detail pages and enquiry journey around the darker charcoal-green, rust and warm-neutral palette.
2. **Conversion-focused homepage:** make the agency's service, trust signals and contact routes clear, with obvious paths for buyers and property owners.
3. **Catalogue usability:** improve property cards and, as needed, add useful discovery filters and responsive layouts.
4. **Listing detail presentation:** improve photo presentation, property facts, location/context and enquiry calls to action.
5. **Production email and texts:** create the Resend and Africa's Talking accounts, verify the sending address or domain, set the variables above, and send one real enquiry and one password reset to check them.
6. **Brand finalisation:** confirm the final public brand name, logo and client-approved visual assets/copy. The current LEUK label is the text currently in the app and should be confirmed before the public launch.

Possible later enhancements include interactive property maps, 360-degree tours and 3D floor plans. They are not required for the first client-facing milestone.

## Project decisions

Key decisions currently documented in [DECISIONS.md](DECISIONS.md) include:

- One Rails application instead of separate Rails and Next.js applications.
- Rails 8.1 for supported security maintenance.
- A dedicated PostgreSQL role following least privilege.
- Keeping the working copy outside OneDrive.
- Owner/agent access boundaries, deactivation and role assignment rules.

The earlier decision to build the dashboard first describes the previous development sequence. The current delivery priority has shifted: preserve the admin foundation and focus the next milestone on the public website and lead-generation journey.
