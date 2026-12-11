# frozen_string_literal: true

require "test_helper"

class Employment::SeedCatalogDocumentsTest < ActiveSupport::TestCase
  test "seeds fde catalog resume and is idempotent" do
    first = Employment::SeedCatalogDocuments.new.call
    assert first.ok?, first.errors.inspect
    assert first.documents.any?
    fde = first.documents.find { |d| d.catalog_key == "fde" }
    assert fde
    assert_equal "catalog", fde.source
    assert_equal "resume", fde.kind
    assert fde.file.attached?

    count = Employment::Document.count
    second = Employment::SeedCatalogDocuments.new.call
    assert second.ok?
    assert_equal count, Employment::Document.count
    assert_equal fde.id, second.documents.find { |d| d.catalog_key == "fde" }.id
  end

  test "promotes matching upload fingerprint to catalog_key swe" do
    path = Employment::Resumes.path_for("swe")
    skip "swe resume file missing" unless path && File.file?(path)

    upload = Employment::UpsertDocument.new.call(
      io: path.to_s,
      kind: "resume",
      source: "upload",
      filename: File.basename(path),
      content_type: "application/pdf"
    )
    assert upload.ok?
    assert_nil upload.document.catalog_key

    seed = Employment::SeedCatalogDocuments.new.call
    assert seed.ok?, seed.errors.inspect
    swe = Employment::Document.find_by(catalog_key: "swe")
    assert swe
    assert_equal upload.document.id, swe.id
    assert_equal "catalog", swe.source
  end
end
