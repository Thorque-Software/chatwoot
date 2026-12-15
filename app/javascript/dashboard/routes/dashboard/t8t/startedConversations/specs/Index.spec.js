import { mount, flushPromises, enableAutoUnmount } from '@vue/test-utils';
import { createRouter, createMemoryHistory } from 'vue-router';
import Index from '../Index.vue';
import T8tStartedConversationsAPI from '../../api/startedConversations';
import T8tFeaturesAPI from '../../api/features';
import { useT8tFeatures } from '../../composables/useT8tFeatures';

vi.mock('vue-i18n', async importOriginal => ({
  ...(await importOriginal()),
  useI18n: () => ({ t: key => key, locale: { value: 'es' } }),
}));
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));

enableAutoUnmount(afterEach);

const report = {
  timezone: 'America/Argentina/Buenos_Aires',
  since: '2026-12-01',
  until: '2026-12-31',
  currency: 'USD',
  pricing: {
    marketing_message_cost: 0.0618,
    utility_message_cost: 0.026,
    authentication_message_cost: 0.026,
    service_message_cost: 0.026,
    free_service_messages_per_month: 1000,
    effective_date: '2026-10-01',
  },
  totals: {
    conversations: 3,
    client_initiated: 2,
    business_initiated: 1,
    marketing_started: 1,
    billable_messages: 4,
    average_cost_per_conversation: 0.09,
    messages: {
      marketing: 2,
      utility: 1,
      authentication: 0,
      service_total: 3,
      service_free: 2,
      service_billable: 1,
    },
    cost: {
      marketing: 0.2,
      utility: 0.05,
      authentication: 0,
      service: 0.02,
      total: 0.27,
    },
  },
  by_inbox: [
    {
      id: 3,
      name: 'Ventas',
      phone_number: '+5491100000000',
      conversations: 3,
      client_initiated: 2,
      marketing_started: 1,
      cost: { total: 0.27 },
    },
  ],
};

const mountPage = async () => {
  const router = createRouter({
    history: createMemoryHistory(),
    routes: [
      {
        path: '/app/accounts/:accountId/t8t/conversaciones-iniciadas',
        name: 't8t_started_conversations',
        component: { template: '<div />' },
      },
      { path: '/:pathMatch(.*)*', component: { template: '<div />' } },
    ],
  });
  await router.push({
    name: 't8t_started_conversations',
    params: { accountId: '1' },
    query: { preset: 'custom', since: '2026-12-01', until: '2026-12-31' },
  });
  const wrapper = mount(Index, { global: { plugins: [router] } });
  await flushPromises();
  return wrapper;
};

describe('T8t started conversations panel', () => {
  beforeEach(() => {
    useT8tFeatures().features.value = {
      timezone: 'America/Argentina/Buenos_Aires',
      started_conversations: { enabled: true },
    };
    vi.spyOn(T8tFeaturesAPI, 'get').mockResolvedValue({
      data: {
        timezone: 'America/Argentina/Buenos_Aires',
        started_conversations: { enabled: true },
      },
    });
    vi.spyOn(T8tStartedConversationsAPI, 'getReport').mockResolvedValue({
      data: report,
    });
  });

  afterEach(() => {
    useT8tFeatures().features.value = null;
    vi.restoreAllMocks();
  });

  it('loads the report for the selected range and shows counts and estimated cost', async () => {
    const wrapper = await mountPage();

    expect(T8tStartedConversationsAPI.getReport).toHaveBeenCalledWith({
      since: '2026-12-01',
      until: '2026-12-31',
    });
    expect(wrapper.text()).toContain('T8T.STARTED_CONVERSATIONS.TITLE');
    expect(wrapper.find('[data-testid="started-total"]').text()).toBe('3');
    expect(wrapper.find('[data-testid="started-marketing"]').text()).toBe('1');
    expect(wrapper.find('[data-testid="started-cost"]').text()).toContain(
      '0,27'
    );
    expect(wrapper.text()).toContain('Ventas');
    expect(wrapper.text()).toContain(
      'T8T.STARTED_CONVERSATIONS.NOTE.NO_CONVERSATION_RATE'
    );
  });
});
