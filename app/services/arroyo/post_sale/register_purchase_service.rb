class Arroyo::PostSale::RegisterPurchaseService
  pattr_initialize [:conversation!, :timestamp!]

  def perform
    return unless eligible?

    conversation.with_lock do
      purchase = if opportunity
                   Arroyo::PostSalePurchase.find_by(opportunity: opportunity)
                 else
                   Arroyo::PostSalePurchase.where(conversation: conversation).order(id: :desc).first
                 end
      purchase || create_purchase
    end
  end

  private

  def eligible?
    conversation.inbox.channel_type == 'Channel::Whatsapp' && conversation.inbox.channel.provider == 'whatsapp_cloud' &&
      !conversation.contact.blocked? && (conversation.label_list + conversation.contact.label_list).exclude?(setting.do_not_contact_label)
  end

  def create_purchase
    purchase = Arroyo::PostSalePurchase.create!(
      account: conversation.account, conversation: conversation, contact: conversation.contact,
      inbox: conversation.inbox, seller: opportunity&.result_user || conversation.assignee, purchased_at: timestamp, recorded_at: timestamp,
      product: opportunity&.product.presence || product, rubro: rubro_config['key'], opportunity: opportunity
    )
    Arroyo::FollowUp::STAGES.each { |stage| purchase.follow_ups.create!(account: purchase.account, stage: stage) }
    purchase
  end

  def product
    value = conversation.custom_attributes['producto_comprado'].presence || conversation.contact.custom_attributes['producto_comprado'].presence
    value || rubro_config['post_sale_product'] || I18n.t('arroyo.post_sale.products.generic', locale: conversation.account.locale)
  end

  def opportunity
    return unless Arroyo::Commercial::Lifecycle.enabled?(conversation.account)

    @opportunity ||= Arroyo::Opportunity.where(conversation: conversation, state: 'won').order(id: :desc).first
  end

  def rubro_config
    @rubro_config ||= setting.rubro_for(conversation.label_list)
  end

  def setting
    @setting ||= Arroyo::Setting.for(conversation.account)
  end
end
