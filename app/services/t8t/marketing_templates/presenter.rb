class T8t::MarketingTemplates::Presenter
  TEMPLATE_FIELDS = %w[id name language status category parameter_format components rejected_reason quality_score
                       sub_category].freeze

  def inbox(inbox)
    channel = inbox.channel
    {
      id: inbox.id,
      name: inbox.name,
      phone_number: channel.phone_number,
      templates: marketing_templates(channel)
    }
  end

  private

  def marketing_templates(channel)
    Array(channel.message_templates)
      .select { |template| template['category'].to_s.upcase == 'MARKETING' }
      .map { |template| template.slice(*TEMPLATE_FIELDS) }
      .sort_by { |template| [template['name'].to_s, template['language'].to_s] }
  end
end
