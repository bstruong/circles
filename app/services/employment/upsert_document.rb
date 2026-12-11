# frozen_string_literal: true

require "digest"

module Employment
  # Content-addressed find-or-create for the document library.
  class UpsertDocument
    Result = Data.define(:ok?, :document, :error, :created?)

    def call(io:, kind:, source:, label: nil, catalog_key: nil, filename: nil, content_type: nil)
      return fail!("kind required") if kind.blank?
      return fail!("source required") if source.blank?
      return fail!("io required") if io.nil?

      bytes = read_bytes(io)
      return fail!("empty file") if bytes.blank?

      digest = Digest::SHA256.hexdigest(bytes)
      if (existing = Document.find_by(fingerprint: digest))
        return Result.new(ok?: true, document: existing, error: nil, created?: false)
      end

      name = filename.presence || label.presence || "document"
      doc = Document.new(
        kind: kind,
        label: label.presence || name,
        fingerprint: digest,
        source: source,
        catalog_key: catalog_key.presence,
        metadata: {
          "original_filename" => name,
          "content_type" => content_type.presence,
          "byte_size" => bytes.bytesize
        }.compact
      )
      return fail!(doc.errors.full_messages.to_sentence) unless doc.save

      doc.file.attach(
        io: StringIO.new(bytes),
        filename: name,
        content_type: content_type.presence || "application/octet-stream"
      )
      Result.new(ok?: true, document: doc, error: nil, created?: true)
    rescue ActiveRecord::RecordNotUnique
      again = Document.find_by!(fingerprint: digest)
      Result.new(ok?: true, document: again, error: nil, created?: false)
    end

    private

    def fail!(msg) = Result.new(ok?: false, document: nil, error: msg, created?: false)

    def read_bytes(io)
      if io.respond_to?(:read)
        pos = io.pos if io.respond_to?(:pos)
        data = io.read
        io.rewind if io.respond_to?(:rewind)
        io.pos = pos if pos && io.respond_to?(:pos=)
        data
      else
        File.binread(io)
      end
    end
  end
end
