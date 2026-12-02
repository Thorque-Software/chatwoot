require 'rails_helper'

RSpec.describe 'Super Admin account modules', type: :request do
  let!(:super_admin) { create(:super_admin) }
  let!(:account) { create(:account) }

  describe 'GET /super_admin/accounts/:account_id/modules' do
    context 'when it is an unauthenticated user' do
      it 'redirects to the sign in page' do
        get "/super_admin/accounts/#{account.id}/modules"

        expect(response).to have_http_status(:redirect)
      end
    end

    context 'when it is an authenticated super admin' do
      before { sign_in(super_admin, scope: :super_admin) }

      it 'renders the module configuration panel' do
        get "/super_admin/accounts/#{account.id}/modules"

        expect(response).to have_http_status(:success)
        expect(response.body).to include(I18n.t('thorque.admin.modules.title'))
        expect(response.body).to include('Guía de configuración de Arroyo')
      end
    end
  end

  describe 'PATCH /super_admin/accounts/:account_id/modules' do
    before { sign_in(super_admin, scope: :super_admin) }

    it 'updates a module' do
      patch "/super_admin/accounts/#{account.id}/modules", params: {
        section: 'module',
        module: 'post_sale',
        enabled: '1',
        config_json: { 'send_hour_local' => 9 }.to_json
      }

      expect(response).to have_http_status(:redirect)
      config = Thorque::AccountConfig.for(account)
      expect(config.module_enabled?(:post_sale)).to be(true)
      expect(config.module_config(:post_sale)['send_hour_local']).to eq(9)
    end

    it 'updates the account timezone and labels' do
      patch "/super_admin/accounts/#{account.id}/modules", params: {
        section: 'account',
        timezone: 'America/Argentina/Cordoba',
        labels_json: { 'lost' => 'no-interesado' }.to_json
      }

      expect(response).to have_http_status(:redirect)
      config = Thorque::AccountConfig.for(account)
      expect(config.timezone).to eq('America/Argentina/Cordoba')
      expect(config.labels['lost']).to eq('no-interesado')
    end

    it 'stores a Meta ads token' do
      patch "/super_admin/accounts/#{account.id}/modules", params: {
        section: 'account',
        labels_json: { 'lost' => 'no-interesado' }.to_json,
        meta_ads_token: 'secret-token'
      }

      expect(response).to have_http_status(:redirect)
      expect(Thorque::AccountConfig.for(account).meta_ads_token).to eq('secret-token')
    end

    it 'keeps the current Meta ads token when the field is blank' do
      Thorque::AccountConfig.for(account).update!(meta_ads_token: 'existing-token')

      patch "/super_admin/accounts/#{account.id}/modules", params: {
        section: 'account',
        labels_json: { 'lost' => 'no-interesado' }.to_json,
        meta_ads_token: ''
      }

      expect(response).to have_http_status(:redirect)
      expect(Thorque::AccountConfig.for(account).meta_ads_token).to eq('existing-token')
    end

    it 'clears the Meta ads token' do
      Thorque::AccountConfig.for(account).update!(meta_ads_token: 'existing-token')

      patch "/super_admin/accounts/#{account.id}/modules", params: {
        section: 'account',
        labels_json: { 'lost' => 'no-interesado' }.to_json,
        clear_meta_ads_token: '1'
      }

      expect(response).to have_http_status(:redirect)
      expect(Thorque::AccountConfig.for(account).meta_ads_token).to be_nil
    end

    it 'rejects invalid JSON without saving' do
      patch "/super_admin/accounts/#{account.id}/modules", params: {
        section: 'module',
        module: 'post_sale',
        enabled: '1',
        config_json: '{'
      }

      expect(response).to have_http_status(:redirect)
      expect(flash[:alert]).to be_present
      expect(Thorque::AccountConfig.for(account)).to be_new_record
    end

    it 'rejects unknown modules' do
      patch "/super_admin/accounts/#{account.id}/modules", params: {
        section: 'module',
        module: 'unknown',
        enabled: '1',
        config_json: '{}'
      }

      expect(response).to have_http_status(:redirect)
      expect(flash[:alert]).to be_present
    end
  end
end
