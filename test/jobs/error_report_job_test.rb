require "test_helper"

class ErrorReportJobTest < ActiveJob::TestCase
  URL = "https://atelier.example/errors".freeze

  setup do
    @original = ENV.values_at("PERONIX_ERRORS_URL", "PERONIX_ERRORS_TOKEN")
    ENV["PERONIX_ERRORS_URL"] = URL
    ENV["PERONIX_ERRORS_TOKEN"] = "app-token"
  end

  teardown do
    ENV["PERONIX_ERRORS_URL"], ENV["PERONIX_ERRORS_TOKEN"] = @original
  end

  test "a new error is queued to be told to Atelier with its first occurrence" do
    report "boom"

    assert_enqueued_with(job: Atelier::ErrorReportJob, args: [ SolidErrors::Occurrence.last ])
  end

  test "an error seen again is not told again, but one that comes back after it was resolved is" do
    report "boom"
    clear_enqueued_jobs

    assert_no_enqueued_jobs(only: Atelier::ErrorReportJob) { report "boom" }

    SolidErrors::Error.last.update!(resolved_at: Time.current)
    report "boom"
    assert_enqueued_with(job: Atelier::ErrorReportJob, args: [ SolidErrors::Occurrence.last ])
  end

  test "nothing is queued while Atelier is not set up" do
    ENV["PERONIX_ERRORS_TOKEN"] = nil

    assert_no_enqueued_jobs(only: Atelier::ErrorReportJob) { report "boom" }
  end

  test "it sends the occurrence as the feed shows it, with the app's token" do
    occurrence = create_error.occurrences.create!(backtrace: "", context: { route: "GET /posts/:id(.:format)" })
    sent = stub_request(:post, URL)
      .with(headers: { "Authorization" => "Bearer app-token", "Content-Type" => "application/json" },
            body: Atelier::ErrorFeed.entry(occurrence).to_json)
      .to_return(status: 202)

    Atelier::ErrorReportJob.perform_now(occurrence)

    assert_requested sent
    assert_equal "GET /posts/:id(.:format)", Atelier::ErrorFeed.entry(occurrence)[:route]
  end

  test "Atelier refusing it is an error, so the job runs again" do
    occurrence = create_error.occurrences.create!(backtrace: "", context: {})
    stub_request(:post, URL).to_return(status: 503)

    assert_raises(Atelier::ErrorReport::Refused) { Atelier::ErrorReportJob.new.perform(occurrence) }
  end

  test "Atelier not answering in time is retried later" do
    occurrence = create_error.occurrences.create!(backtrace: "", context: {})
    stub_request(:post, URL).to_timeout

    assert_enqueued_with(job: Atelier::ErrorReportJob, args: [ occurrence ]) { Atelier::ErrorReportJob.perform_now(occurrence) }
  end

  test "an occurrence deleted before the job ran is dropped" do
    occurrence = create_error.occurrences.create!(backtrace: "", context: {})
    job = Atelier::ErrorReportJob.new(occurrence).serialize
    occurrence.destroy!

    assert_nothing_raised { ActiveJob::Base.execute(job) }
  end

  private

  def report(message)
    Rails.error.report(StandardError.new(message), handled: true)
  end
end
