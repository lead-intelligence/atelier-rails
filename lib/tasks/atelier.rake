namespace :atelier do
  # EMAIL and PASSWORD come in the environment, never in the arguments, which
  # ps shows. It exits 3, and changes nothing, when the account exists.
  desc "Make the owner's account for EMAIL with PASSWORD (Atelier runs it)"
  task owner: :environment do
    exit 3 unless User.create_atelier_owner!(email: ENV.fetch("EMAIL"), password: ENV.fetch("PASSWORD"))
  end

  desc "List the accounts a tester can sign in as, owner first (Atelier runs it)"
  task people: :environment do
    User.atelier_people.each { |user| puts "#{user.email_address}\t#{user.atelier_label}" }
  end

  desc "List the roles a person can be given, key<TAB>label (Atelier runs it)"
  task roles: :environment do
    User.atelier_roles.each { |key, label| puts "#{key}\t#{label}" }
  end

  desc "Give EMAIL access and print a link to choose its password (Atelier runs it)"
  task access: :environment do
    user = User.give_atelier_access!(email: ENV.fetch("EMAIL"), name: ENV["NAME"], role: ENV["ROLE"])
    puts Rails.application.routes.url_helpers.edit_password_url(user.password_reset_token, **ActionMailer::Base.default_url_options)
  rescue ActiveRecord::RecordInvalid, ArgumentError => e
    abort e.message
  end
end
