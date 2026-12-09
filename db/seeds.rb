# Records the app needs in every environment. Safe to run on every deploy.
#
# The owner account is the only way into the admin on a fresh database, so it is created here.
# Credentials come from the environment, never from this file. An existing owner is left alone,
# so a later deploy never resets a password.

if ENV["OWNER_EMAIL"].present?
  User.find_or_create_by!(email_address: ENV["OWNER_EMAIL"]) do |user|
    user.name = ENV.fetch("OWNER_NAME")
    user.phone = ENV.fetch("OWNER_PHONE")
    user.password = ENV.fetch("OWNER_PASSWORD")
    user.role = "owner"
  end
else
  warn "Seeds: OWNER_EMAIL is not set, so no owner account was created."
end
