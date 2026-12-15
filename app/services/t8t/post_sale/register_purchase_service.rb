class T8t::PostSale::RegisterPurchaseService
  pattr_initialize [:conversation!, :timestamp!]

  def perform
    return unless eligible?

    conversation.with_lock do
      purchase = if opportunity
                   T8t::PostSalePurchase.find_by(opportunity: opportunity)
                 else
                   T8t::PostSalePurchase.where(conversation: conversation).order(id: :desc).first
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
    purchase = T8t::PostSalePurchase.create!(
      account: conversation.account, conversation: conversation, contact: conversation.contact,
      inbox: conversation.inbox, seller: opportunity&.result_user || conversation.assignee, purchased_at: timestamp, recorded_at: timestamp,
      product: opportunity&.product.presence || product, rubro: rubro_config['key'], opportunity: opportunity
    )
    T8t::FollowUp::STAGES.each { |stage| purchase.follow_ups.create!(account: purchase.account, stage: stage) }
    purchase
  end

  def product
    value = conversation.custom_attributes['producto_comprado'].presence || conversation.contact.custom_attributes['producto_comprado'].presence
    value || rubro_config['post_sale_product'] || I18n.t('t8t.post_sale.products.generic', locale: conversation.account.locale)
  end

  def opportunity
    return unless T8t::Commercial::Lifecycle.enabled?(conversation.account)

    @opportunity ||= T8t::Opportunity.where(conversation: conversation, state: 'won').order(id: :desc).first
  end

  def rubro_config
    @rubro_config ||= setting.rubro_for(conversation.label_list)
  end

  def setting
    @setting ||= T8t::Setting.for(conversation.account)
  end
end
