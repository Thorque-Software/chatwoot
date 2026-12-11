require 'rails_helper'

RSpec.describe Arroyo::Commercial::FollowUpJob do
  let(:seller) { create(:user, account: enabled, role: :agent) }
  let(:enabled) { create(:account) }
  let(:disabled) { create(:account) }
  let(:service) { instance_double(Arroyo::Commercial::FollowUpDispatchService, perform: nil) }
  let(:zone) { ActiveSupport::TimeZone['America/Argentina/Buenos_Aires'] }

  before do
    setting = Arroyo::Setting.for(enabled)
    setting.merge_config(agent_panel: { enabled: true, funnel_enabled: true, seller_ids: [seller.id] }, follow_up: { enabled: true })
    setting.save!
    Arroyo::Setting.for(disabled).save!
    allow(Arroyo::Commercial::FollowUpDispatchService).to receive(:new).and_return(service)
  end

  it 'runs only for accounts that turned the follow-ups on, at their send hour' do
    described_class.perform_now(now: zone.parse('2026-10-21 10:00'))

    expect(Arroyo::Commercial::FollowUpDispatchService).to have_received(:new).once.with(account: enabled)
    expect(service).to have_received(:perform).once
  end

  it 'skips the accounts whose send hour has not come' do
    described_class.perform_now(now: zone.parse('2026-10-21 11:00'))

    expect(Arroyo::Commercial::FollowUpDispatchService).not_to have_received(:new)
  end

  it 'uses the hour configured in the follow-ups module' do
    setting = Arroyo::Setting.for(enabled)
    setting.update_module(:follow_ups, send_hour_local: 13)
    setting.save!

    described_class.perform_now(now: zone.parse('2026-10-21 10:00'))
    expect(Arroyo::Commercial::FollowUpDispatchService).not_to have_received(:new)

    described_class.perform_now(now: zone.parse('2026-10-21 13:00'))
    expect(Arroyo::Commercial::FollowUpDispatchService).to have_received(:new).once.with(account: enabled)
  end

  it 'falls back to ten when the configured hour is invalid' do
    setting = Arroyo::Setting.for(enabled)
    setting.update_module(:follow_ups, send_hour_local: 'mediodía')
    setting.save!

    described_class.perform_now(now: zone.parse('2026-10-21 10:00'))
    expect(Arroyo::Commercial::FollowUpDispatchService).to have_received(:new).once
  end
end
