class T8t::ContactMessages::WhatsappPayload
  def initialize(attachment:, to:)
    @attachment = attachment
    @to = to
  end

  def perform
    {
      recipient_type: 'individual',
      to: @to,
      type: 'contacts',
      contacts: [{
        name: name_payload,
        phones: [{ phone: phone, type: 'CELL' }]
      }]
    }
  end

  private

  def name_payload
    full_name = [meta[:firstName], meta[:lastName]].compact_blank.join(' ').presence || phone
    first_name, last_name = full_name.split(' ', 2)
    payload = { formatted_name: full_name, first_name: first_name }
    payload[:last_name] = last_name if last_name.present?
    payload
  end

  def meta
    (@attachment.meta || {}).with_indifferent_access
  end

  def phone
    @attachment.fallback_title.to_s.strip
  end
end
