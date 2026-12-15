require 'rails_helper'

RSpec.describe T8t::Commercial::FollowUpJob do
  let(:seller) { create(:user, account: enabled, role: :agent) }
  let(:enabled) { create(:account) }
  let(:disabled) { create(:account) }
  let(:service) { instance_double(T8t::Commercial::FollowUpDispatchService, perform: nil) }
  let(:zone) { ActiveSupport::TimeZone['America/Argentina/Buenos_Aires'] }

  before do
    setting = T8t::Setting.for(enabled)
    setting.merge_config(agent_panel: { enabled: true, funnel_enabled: true, seller_ids: [seller.id] }, follow_up: { enabled: true })
    setting.save!
    T8t::Setting.for(disabled).save!
    allow(T8t::Commercial::FollowUpDispatchService).to receive(:new).and_return(service)
  end

  it 'runs only for accounts that turned the follow-ups on, at their send hour' do
    described_class.perform_now(now: zone.parse('2026-10-21 10:00'))

    expect(T8t::Commercial::FollowUpDispatchService).to have_received(:new).once.with(account: enabled)
    expect(service).to have_received(:perform).once
  end

  it 'skips the accounts whose send hour has not come' do
    described_class.perform_now(now: zone.parse('2026-10-21 11:00'))

    expect(T8t::Commercial::FollowUpDispatchService).not_to have_received(:new)
  end

  it 'uses the hour configured in the follow-ups module' do
    setting = T8t::Setting.for(enabled)
    setting.update_module(:follow_ups, send_hour_local: 13)
    setting.save!

    described_class.perform_now(now: zone.parse('2026-10-21 10:00'))
    expect(T8t::Commercial::FollowUpDispatchService).not_to have_received(:new)

    described_class.perform_now(now: zone.parse('2026-10-21 13:00'))
    expect(T8t::Commercial::FollowUpDispatchService).to have_received(:new).once.with(account: enabled)
  end

  it 'falls back to ten when the configured hour is invalid' do
    setting = T8t::Setting.for(enabled)
    setting.update_module(:follow_ups, send_hour_local: 'mediodía')
    setting.save!

    described_class.perform_now(now: zone.parse('2026-10-21 10:00'))
    expect(T8t::Commercial::FollowUpDispatchService).to have_received(:new).once
  end
end
