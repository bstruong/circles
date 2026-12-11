# frozen_string_literal: true

class Employment::Document < ApplicationRecord
  self.table_name = "employment_documents"

  KINDS = %w[resume cover].freeze
  SOURCES = %w[catalog upload].freeze

  has_one_attached :file

  has_many :resume_applications,
    class_name: "Employment::Application",
    foreign_key: :resume_document_id,
    inverse_of: :resume_document,
    dependent: :restrict_with_exception
  has_many :cover_applications,
    class_name: "Employment::Application",
    foreign_key: :cover_document_id,
    inverse_of: :cover_document,
    dependent: :nullify

  validates :kind, :label, :fingerprint, :source, presence: true
  validates :kind, inclusion: { in: KINDS }
  validates :source, inclusion: { in: SOURCES }
  validates :fingerprint, uniqueness: true, length: { is: 64 }
  validates :catalog_key, uniqueness: true, allow_nil: true
  validate :catalog_requires_key

  scope :resumes, -> { where(kind: "resume") }
  scope :covers, -> { where(kind: "cover") }
  scope :catalog, -> { where(source: "catalog") }

  private

  def catalog_requires_key
    return unless source == "catalog"
    return if catalog_key.present?

    errors.add(:catalog_key, "required for catalog documents")
  end
end
