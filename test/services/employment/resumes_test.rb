# frozen_string_literal: true

require "test_helper"

class Employment::ResumesTest < ActiveSupport::TestCase
  test "suggest_for maps role families to catalog keys" do
    assert_equal "fde", Employment::Resumes.suggest_for("Solutions Engineer")
    assert_equal "swe", Employment::Resumes.suggest_for("Software Engineer")
    assert_equal "swe", Employment::Resumes.suggest_for("Product Engineer")
    assert_equal "swe", Employment::Resumes.suggest_for("Applied AI Engineer")
    assert_nil Employment::Resumes.suggest_for("Intern")
  end

  test "swe and fde catalog files exist" do
    assert File.file?(Employment::Resumes.path_for("fde"))
    assert File.file?(Employment::Resumes.path_for("swe"))
  end
end
