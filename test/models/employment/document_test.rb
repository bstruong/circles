# frozen_string_literal: true

require "test_helper"

class Employment::DocumentTest < ActiveSupport::TestCase
  test "requires kind label fingerprint source and unique fingerprint" do
    doc = Employment::Document.new
    assert_not doc.valid?
    assert_includes doc.errors[:kind], "can't be blank"
    assert_includes doc.errors[:fingerprint], "can't be blank"

    doc.assign_attributes(
      kind: "resume",
      label: "Unique",
      fingerprint: "a" * 64,
      source: "upload"
    )
    assert doc.valid?, doc.errors.full_messages.to_sentence

    doc.save!
    dup = Employment::Document.new(
      kind: "resume", label: "x", fingerprint: "a" * 64, source: "upload"
    )
    assert_not dup.valid?
    assert_includes dup.errors[:fingerprint], "has already been taken"
  end

  test "catalog source requires catalog_key" do
    doc = Employment::Document.new(
      kind: "resume", label: "FDE", fingerprint: "b" * 64, source: "catalog"
    )
    assert_not doc.valid?
    assert_includes doc.errors[:catalog_key], "required for catalog documents"
  end
end
