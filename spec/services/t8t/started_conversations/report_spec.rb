require 'rails_helper'

RSpec.describe T8t::StartedConversations::Report do
  let(:account) { create(:account) }
  let(:channel) do
    create(:channel_whatsapp, account: account, provider: 'whatsapp_cloud', sync_templates: false,
                              validate_provider_config: false, phone_number: '+5491100000001')
  end
  let(:inbox) { channel.inbox }
  let(:zone) { ActiveSupport::TimeZone['America/Argentina/Buenos_Aires'] }
  let(:since) { '2026-12-01' }
  let(:until_date) { '2026-12-31' }

  def configure(overrides = {})
    config = T8t::AccountConfig.for(account)
    config.update_module(:started_conversations, {
      enabled: true,
      inbox_ids: [inbox.id],
      currency: 'USD',
      marketing_message_cost: 0.1,
      utility_message_cost: 0.05,
      authentication_message_cost: 0.04,
      service_message_cost: 0.02,
      free_service_messages_per_month: 2
    }.merge(overrides))
    config.save!
  end

  def build_report(range_since: since, range_until: until_date)
    filters = T8t::StartedConversations::Filters.new(account: account, params: { since: range_since, until: range_until })
    described_class.new(filters: filters).build
  end

  def create_conversation(created_at:, contact:)
    create(:conversation, account: account, inbox: inbox, contact: contact, contact_inbox:
      create(:contact_inbox, contact: contact, inbox: inbox), created_at: created_at, updated_at: created_at)
  end

  def create_message(conversation, type:, created_at:, status: :delivered, **options)
    attributes = { account: account, inbox: inbox, conversation: conversation, message_type: type,
                   status: status, private: options.fetch(:private_flag, false), created_at: created_at,
                   updated_at: created_at }
    attributes[:additional_attributes] = { template_params: options[:template_params] } if options[:template_params]
    create(:message, attributes)
  end

  before { configure }

  it 'counts started conversations and estimates delivered message costs' do
    client_started = create_conversation(created_at: zone.parse('2026-12-05 10:00'), contact: create(:contact, account: account))
    create_message(client_started, type: :incoming, status: :sent, created_at: zone.parse('2026-12-05 10:00'))
    create_message(client_started, type: :outgoing, status: :delivered, created_at: zone.parse('2026-12-05 10:05'))
    create_message(client_started, type: :outgoing, status: :read, created_at: zone.parse('2026-12-05 10:10'))
    create_message(client_started, type: :outgoing, status: :delivered, created_at: zone.parse('2026-12-05 10:15'))
    create_message(client_started, type: :outgoing, status: :failed, created_at: zone.parse('2026-12-05 10:16'))
    create_message(client_started, type: :outgoing, status: :sent, created_at: zone.parse('2026-12-05 10:17'))
    create_message(client_started, type: :outgoing, status: :delivered, private_flag: true, created_at: zone.parse('2026-12-05 10:18'))

    marketing_started = create_conversation(created_at: zone.parse('2026-12-06 11:00'), contact: create(:contact, account: account))
    marketing = { name: 'promo', category: 'MARKETING', language: 'es_AR', processed_params: {} }
    utility = { name: 'aviso', category: 'UTILITY', language: 'es_AR', processed_params: {} }
    create_message(marketing_started, type: :outgoing, status: :delivered, created_at: zone.parse('2026-12-06 11:00'), template_params: marketing)
    create_message(marketing_started, type: :outgoing, status: :read, created_at: zone.parse('2026-12-06 11:01'), template_params: marketing)
    create_message(marketing_started, type: :outgoing, status: :delivered, created_at: zone.parse('2026-12-06 11:02'), template_params: utility)

    other_client = create_conversation(created_at: zone.parse('2026-12-07 09:00'), contact: create(:contact, account: account))
    create_message(other_client, type: :incoming, status: :sent, created_at: zone.parse('2026-12-07 09:00'))

    report = build_report

    expect(report[:currency]).to eq('USD')
    expect(report[:totals]).to include(
      conversations: 3,
      client_initiated: 2,
      business_initiated: 1,
      marketing_started: 1,
      billable_messages: 4,
      average_cost_per_conversation: 0.09
    )
    expect(report[:totals][:messages]).to include(
      marketing: 2, utility: 1, authentication: 0,
      service_total: 3, service_free: 2, service_billable: 1
    )
    expect(report[:totals][:cost]).to include(
      marketing: 0.2, utility: 0.05, authentication: 0.0, service: 0.02, total: 0.27
    )
    expect(report[:by_inbox].sole).to include(
      id: inbox.id, name: inbox.name, phone_number: '+5491100000001',
      conversations: 3, client_initiated: 2, marketing_started: 1
    )
  end

  it 'counts only conversations initiated by the client or by a marketing template' do
    client_started = create_conversation(created_at: zone.parse('2026-12-05 10:00'), contact: create(:contact, account: account))
    create_message(client_started, type: :incoming, status: :sent, created_at: zone.parse('2026-12-05 10:00'))

    marketing_started = create_conversation(created_at: zone.parse('2026-12-06 11:00'), contact: create(:contact, account: account))
    marketing = { name: 'promo', category: 'MARKETING', language: 'es_AR', processed_params: {} }
    create_message(marketing_started, type: :outgoing, status: :delivered,
                                      created_at: zone.parse('2026-12-06 11:00'), template_params: marketing)

    manual_started = create_conversation(created_at: zone.parse('2026-12-07 12:00'), contact: create(:contact, account: account))
    create_message(manual_started, type: :outgoing, status: :delivered, created_at: zone.parse('2026-12-07 12:00'))

    report = build_report

    expect(report[:totals]).to include(
      conversations: 2,
      client_initiated: 1,
      business_initiated: 2,
      marketing_started: 1
    )
    expect(report[:by_inbox].sole).to include(conversations: 2, client_initiated: 1, marketing_started: 1)
  end

  it 'applies the monthly free service tier per number and month, including messages before a partial range' do
    conversation = create_conversation(created_at: zone.parse('2026-12-01 09:00'), contact: create(:contact, account: account))
    create_message(conversation, type: :incoming, status: :sent, created_at: zone.parse('2026-12-01 09:00'))
    create_message(conversation, type: :outgoing, status: :delivered, created_at: zone.parse('2026-12-01 09:05'))
    create_message(conversation, type: :outgoing, status: :delivered, created_at: zone.parse('2026-12-02 09:05'))
    create_message(conversation, type: :outgoing, status: :delivered, created_at: zone.parse('2026-12-02 09:10'))

    report = build_report(range_since: '2026-12-02', range_until: '2026-12-31')

    expect(report[:totals][:messages]).to include(
      service_total: 2, service_free: 1, service_billable: 1
    )
    expect(report[:totals][:cost][:service]).to eq(0.02)
  end

  it 'resets the free service tier each month' do
    conversation = create_conversation(created_at: zone.parse('2026-11-30 09:00'), contact: create(:contact, account: account))
    create_message(conversation, type: :incoming, status: :sent, created_at: zone.parse('2026-11-30 09:00'))
    2.times { create_message(conversation, type: :outgoing, status: :delivered, created_at: zone.parse('2026-11-30 09:05')) }
    2.times { create_message(conversation, type: :outgoing, status: :delivered, created_at: zone.parse('2026-12-01 09:05')) }

    report = build_report(range_since: '2026-11-30', range_until: '2026-12-01')

    expect(report[:totals][:messages]).to include(
      service_total: 4, service_free: 4, service_billable: 0
    )
  end
end
