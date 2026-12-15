require 'rails_helper'

RSpec.describe T8t::Modules do
  it 'registers the modules that exist today' do
    expect(described_class.all.map(&:key)).to contain_exactly(
      'sales_panel',
      'follow_ups',
      'post_sale',
      'window_nudge',
      'ads_attribution',
      'email_marketing',
      'unread_tab',
      'new_message_notifications',
      'reception_bot',
      'marketing_templates',
      'started_conversations'
    )
  end

  it 'exposes the channels of each module' do
    expect(described_class.fetch(:sales_panel).channels).to eq(%w[whatsapp instagram])
    expect(described_class.fetch(:post_sale).channels).to eq(%w[whatsapp])
    expect(described_class.fetch(:email_marketing).channels).to eq(%w[email])
  end

  it 'translates the display name' do
    I18n.with_locale(:es) do
      expect(described_class.fetch(:post_sale).name).to eq('Postventa')
    end
  end

  it 'rejects unknown modules' do
    expect(described_class.registered?(:unknown)).to be(false)
    expect { described_class.fetch(:unknown) }.to raise_error(KeyError)
  end
end
