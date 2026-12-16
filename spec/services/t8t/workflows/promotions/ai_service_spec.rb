require 'rails_helper'

RSpec.describe T8t::Workflows::Promotions::AiService do
  let(:account) { create(:account) }
  let(:inbox) { create(:inbox, account: account) }
  let(:contact) { create(:contact, account: account) }
  let(:conversation) { create(:conversation, account: account, inbox: inbox, contact: contact) }
  let(:config) { T8t::Workflows::Promotions::Config.new('enabled' => true) }
  let(:chat) { instance_double(RubyLLM::Chat) }
  let(:context) { instance_double(RubyLLM::Context) }
  let(:response) { instance_double(RubyLLM::Message, content: { 'asks_promotions' => true, 'search_query' => 'composite' }) }

  before do
    allow(InstallationConfig).to receive(:find_by).and_return(nil)
    allow(contact.account.hooks).to receive(:find_by).and_return(nil)
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with('OPENAI_API_KEY').and_return('sk-test')
    allow(ENV).to receive(:[]).with('OPENAI_API_BASE').and_return(nil)
    allow(chat).to receive(:with_schema).and_return(chat)
    allow(chat).to receive(:with_instructions).and_return(chat)
    allow(chat).to receive(:ask).and_return(response)
    allow(context).to receive(:chat).with(model: Llm::Config::DEFAULT_MODEL, provider: 'openai', assume_model_exists: true).and_return(chat)
    allow(Llm::Config).to receive(:with_api_key).with('sk-test', api_base: 'https://api.openai.com/v1').and_yield(context)
  end

  it 'loads the structured output schema' do
    schema = T8t::Workflows::Promotions::IntentSchema.new.to_json_schema.to_s

    expect(schema).to include('asks_promotions', 'search_query')
  end

  it 'extracts the promotion intent with the AI model' do
    result = described_class.new(conversation: conversation, config: config).detect_promotion_request('¿Tenés promos de composite?')

    expect(result).to eq(asks_promotions: true, query: 'composite')
  end
end
