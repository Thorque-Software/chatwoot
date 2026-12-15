class T8t::Commercial::Error < StandardError
  attr_reader :code, :status

  def initialize(code, status: :unprocessable_entity)
    @code = code
    @status = status
    super(I18n.t("t8t.commercial.errors.#{code}"))
  end
end
