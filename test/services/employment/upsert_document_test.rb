# frozen_string_literal: true

require "test_helper"

class Employment::UpsertDocumentTest < ActiveSupport::TestCase
  test "creates document and reuses same fingerprint" do
    bytes = "%PDF-1.4 same-bytes"
    first = Employment::UpsertDocument.new.call(
      io: StringIO.new(bytes),
      kind: "resume",
      source: "upload",
      filename: "a.pdf",
      content_type: "application/pdf"
    )
    assert first.ok?
    assert first.created?
    assert first.document.file.attached?

    second = Employment::UpsertDocument.new.call(
      io: StringIO.new(bytes),
      kind: "resume",
      source: "upload",
      filename: "b.pdf"
    )
    assert second.ok?
    assert_not second.created?
    assert_equal first.document.id, second.document.id
    assert_equal 1, Employment::Document.where(fingerprint: first.document.fingerprint).count
  end

  test "catalog requires catalog_key" do
    result = Employment::UpsertDocument.new.call(
      io: StringIO.new("x"),
      kind: "resume",
      source: "catalog",
      label: "FDE"
    )
    assert_not result.ok?
    assert_match(/Catalog key/, result.error)
  end
end
