# frozen_string_literal: true

require "test_helper"

class Employment::RunAtsExtractTest < ActiveSupport::TestCase
  include ActiveJob::TestHelper

  test "url create enqueues extract and sets hydrating" do
    assert_enqueued_with(job: Employment::AtsExtractJob) do
      result = Employment::RunAtsExtract.new.call(raw_url: "https://jobs.ashbyhq.com/acme/1")
      assert result.ok?
      assert_equal "hydrating", result.assist.status
    end
  end
end
