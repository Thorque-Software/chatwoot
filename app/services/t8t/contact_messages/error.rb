class T8t::ContactMessages::Error < StandardError
  STATUSES = { 'disabled' => :forbidden }.freeze

  attr_reader :status

  def initialize(key)
    @status = STATUSES.fetch(key.to_s, :unprocessable_entity)
    super(I18n.t("t8t.contact_messages.errors.#{key}"))
  end
end
