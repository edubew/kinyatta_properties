namespace :users do
  desc "Create an owner account. Set OWNER_NAME, OWNER_EMAIL and OWNER_PHONE first; the password is asked for."
  task create_owner: :environment do
    require "io/console"

    password = $stdin.getpass("Password (at least 10 characters): ")
    user = User.new(
      name: ENV.fetch("OWNER_NAME"),
      email_address: ENV.fetch("OWNER_EMAIL"),
      phone: ENV.fetch("OWNER_PHONE"),
      role: "owner",
      password: password
    )

    if user.save
      puts "Created owner #{user.email_address}."
    else
      abort user.errors.full_messages.to_sentence
    end
  end
end
