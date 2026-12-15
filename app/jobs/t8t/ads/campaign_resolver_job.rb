class T8t::Ads::CampaignResolverJob < ApplicationJob
  queue_as :low

  retry_on T8t::Ads::LookupError, wait: 5.minutes, attempts: 3 do |job, error|
    Rails.logger.error "T8t ads: no se pudo resolver la campaña de la conversación #{job.arguments.first}: #{error.message}"
  end

  def perform(conversation_id)
    conversation = Conversation.find(conversation_id)
    ad_id = conversation.additional_attributes['ad_id']
    token = T8t::Setting.for(conversation.account).meta_ads_token
    return if ad_id.blank? || token.blank?

    names = Rails.cache.fetch("t8t/ads/#{ad_id}", expires_in: 1.day) do
      T8t::Ads::CampaignLookupService.new(token: token, ad_id: ad_id).perform
    end
    conversation.update!(additional_attributes: conversation.additional_attributes.merge(names))
    complete_opportunity_origins(conversation, ad_id, names)
  end

  private

  # La consulta guardó el anuncio antes de que llegaran los nombres de Meta: se completan acá.
  def complete_opportunity_origins(conversation, ad_id, names)
    T8t::Opportunity.where(conversation: conversation).where("origin ->> 'ad_id' = ?", ad_id).find_each do |opportunity|
      opportunity.update!(origin: opportunity.origin.merge(names.to_h.stringify_keys.slice(*T8t::Commercial::Origin::NAME_FIELDS)))
    end
  end
end
