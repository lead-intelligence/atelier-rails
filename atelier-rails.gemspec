require_relative "lib/atelier/version"

Gem::Specification.new do |spec|
  spec.name = "atelier-rails"
  spec.version = Atelier::VERSION
  spec.authors = [ "Bruno Costanzo" ]
  spec.homepage = "https://github.com/lead-intelligence/atelier-rails"
  spec.summary = "Connects a Rails app to Atelier, the platform that builds and runs it."
  spec.description = "An engine with the error feed, the error reports, the weekly business numbers, " \
    "the staging sign-in link and the account tasks that Atelier needs from an app."
  spec.license = "MIT"
  spec.metadata = { "source_code_uri" => spec.homepage, "changelog_uri" => "#{spec.homepage}/blob/main/CHANGELOG.md",
    "rubygems_mfa_required" => "true" }

  spec.files = Dir["{app,config,lib}/**/*", "MIT-LICENSE", "README.md", "CHANGELOG.md"]
  spec.required_ruby_version = ">= 3.3"

  spec.add_dependency "rails", ">= 8.1"
  spec.add_dependency "solid_errors", "~> 0.9"
end
