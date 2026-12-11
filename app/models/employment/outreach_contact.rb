class Employment::OutreachContact < ApplicationRecord
  self.table_name = "employment_outreach_contacts"

  KINDS = %w[recruiter hiring_manager founder other].freeze

  validates :full_name, :contact_kind, :company_name, :last_touched_at, presence: true
  validates :email, presence: true, unless: :email_optional?
  validates :contact_kind, inclusion: { in: KINDS }
  validates :email, uniqueness: { case_sensitive: false }, allow_nil: true
  validates :linkedin_url, format: { with: /\Ahttps?:\/\/.+\z/i, message: "must be http(s)" },
    allow_blank: true

  before_validation :normalize_email, :default_last_touched_at

  # LinkedIn InMail / kind=other often lack a unique mailbox. Blank email is allowed
  # when kind is other or a LinkedIn profile URL is present; uniqueness still applies
  # to non-blank emails (Postgres unique index allows multiple NULLs).
  def email_optional?
    contact_kind == "other" || linkedin_url.present?
  end

  private

  def normalize_email
    self.email = email.to_s.strip.downcase.presence
  end

  def default_last_touched_at
    self.last_touched_at ||= Time.current
  end
end
