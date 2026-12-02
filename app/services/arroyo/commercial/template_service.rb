class Arroyo::Commercial::TemplateService < Arroyo::PostSale::TemplateService
  NAMES = %w[seg_dia_1 seg_dia_3 seg_dia_5].freeze
  def initialize(opportunity:, step:)
    @step = step
    @setting = Arroyo::Setting.for(opportunity.account)
    rubro = @setting.rubro_for(opportunity.conversation.label_list)
    # Las plantillas seg_dia_* son es_AR: el producto va siempre en español.
    product = opportunity.product.presence || rubro['product'] || I18n.t('arroyo.commercial.products.generic', locale: :es)
    purchase = Struct.new(:inbox, :seller, :product).new(opportunity.inbox, opportunity.assignee, product)
    super(purchase: purchase, stage: 'd1')
  end

  private

  def variables
    @variables ||= { 'asesor' => @setting.follow_up_signature(purchase.seller&.available_name), 'producto' => purchase.product }
  end

  def template
    @template ||= Array(purchase.inbox.channel.message_templates).find do |item|
      item['name'] == NAMES[@step - 1] && item['language'] == 'es_AR' && item['status'] == 'APPROVED'
    end
  end
end
