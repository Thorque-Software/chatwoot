<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useRoute, useRouter } from 'vue-router';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import T8tStartedConversationsAPI from '../api/startedConversations';
import { useT8tFeatures } from '../composables/useT8tFeatures';
import { todayIn, presetRange } from '../panel/helpers';

const PRESETS = [
  'today',
  'yesterday',
  'last_7_days',
  'this_month',
  'last_month',
  'custom',
];
const FALLBACK_TIMEZONE = 'America/Argentina/Buenos_Aires';

const { t, locale } = useI18n();
const route = useRoute();
const router = useRouter();
const { features, timezone, fetchFeatures } = useT8tFeatures();

const report = ref(null);
const isLoading = ref(false);

const presetOptions = computed(() =>
  PRESETS.map(value => ({
    value,
    label: t(`T8T.STARTED_CONVERSATIONS.PRESETS.${value.toUpperCase()}`),
  }))
);
const preset = computed(() =>
  PRESETS.includes(route.query.preset) ? route.query.preset : 'this_month'
);
const filters = computed(() => {
  if (preset.value === 'custom' && route.query.since && route.query.until) {
    return {
      preset: 'custom',
      since: route.query.since,
      until: route.query.until,
    };
  }
  return {
    preset: preset.value,
    ...presetRange(
      preset.value === 'custom' ? 'this_month' : preset.value,
      todayIn(timezone.value || FALLBACK_TIMEZONE)
    ),
  };
});

const numberFormatter = computed(
  () => new Intl.NumberFormat(locale.value === 'es' ? 'es-AR' : 'en-US')
);
const formatNumber = value => numberFormatter.value.format(Number(value || 0));
const formatCurrency = (value, currency = 'USD') =>
  new Intl.NumberFormat(locale.value === 'es' ? 'es-AR' : 'en-US', {
    style: 'currency',
    currency,
    minimumFractionDigits: 2,
    maximumFractionDigits: 4,
  }).format(Number(value || 0));

const currency = computed(() => report.value?.currency || 'USD');
const totals = computed(
  () =>
    report.value?.totals || {
      conversations: 0,
      client_initiated: 0,
      business_initiated: 0,
      marketing_started: 0,
      billable_messages: 0,
      average_cost_per_conversation: 0,
      messages: {
        marketing: 0,
        utility: 0,
        authentication: 0,
        service_total: 0,
        service_free: 0,
        service_billable: 0,
      },
      cost: {
        marketing: 0,
        utility: 0,
        authentication: 0,
        service: 0,
        total: 0,
      },
    }
);
const pricing = computed(() => report.value?.pricing || {});
const costRows = computed(() => [
  {
    key: 'marketing',
    count: totals.value.messages.marketing,
    rate: pricing.value.marketing_message_cost,
    cost: totals.value.cost.marketing,
  },
  {
    key: 'utility',
    count: totals.value.messages.utility,
    rate: pricing.value.utility_message_cost,
    cost: totals.value.cost.utility,
  },
  {
    key: 'authentication',
    count: totals.value.messages.authentication,
    rate: pricing.value.authentication_message_cost,
    cost: totals.value.cost.authentication,
  },
  {
    key: 'service',
    count: totals.value.messages.service_billable,
    rate: pricing.value.service_message_cost,
    cost: totals.value.cost.service,
    free: totals.value.messages.service_free,
    total: totals.value.messages.service_total,
  },
]);
const inboxRows = computed(() => report.value?.by_inbox || []);

const fetchReport = async () => {
  isLoading.value = true;
  try {
    const { data } = await T8tStartedConversationsAPI.getReport({
      since: filters.value.since,
      until: filters.value.until,
    });
    report.value = data;
  } catch (error) {
    report.value = null;
    useAlert(
      error?.response?.data?.errors?.join(', ') ||
        error?.response?.data?.error ||
        t('T8T.STARTED_CONVERSATIONS.ERROR')
    );
  } finally {
    isLoading.value = false;
  }
};

const updateQuery = changes => {
  router.replace({ query: { ...route.query, ...changes } });
};

const setPreset = value => {
  updateQuery({
    preset: value === 'this_month' ? undefined : value,
    since: value === 'custom' ? filters.value.since : undefined,
    until: value === 'custom' ? filters.value.until : undefined,
  });
};

const setDate = (key, value) => {
  updateQuery({
    preset: 'custom',
    since: key === 'since' ? value : filters.value.since,
    until: key === 'until' ? value : filters.value.until,
  });
};

watch(() => [filters.value.since, filters.value.until], fetchReport, {
  immediate: true,
});

onMounted(async () => {
  if (!features.value) await fetchFeatures();
});
</script>

<template>
  <div
    class="relative w-full min-w-0 px-4 overflow-auto md:px-6 bg-n-surface-1"
  >
    <div class="flex flex-col min-w-0 gap-5 pt-6 pb-12 mx-auto max-w-6xl">
      <header class="flex flex-col gap-2">
        <h1 class="text-heading-1 text-n-slate-12">
          {{ t('T8T.STARTED_CONVERSATIONS.TITLE') }}
        </h1>
        <p class="mb-0 text-body-main text-n-slate-11">
          {{ t('T8T.STARTED_CONVERSATIONS.DESCRIPTION') }}
        </p>
      </header>

      <section
        class="flex flex-wrap items-end gap-3 p-4 border rounded-lg border-n-weak bg-n-background"
      >
        <label class="flex flex-col gap-1 min-w-48">
          <span class="text-label-small font-medium text-n-slate-12">
            {{ t('T8T.STARTED_CONVERSATIONS.PERIOD') }}
          </span>
          <Select
            :model-value="preset"
            :options="presetOptions"
            data-testid="started-conversations-preset"
            @update:model-value="setPreset"
          />
        </label>
        <template v-if="preset === 'custom'">
          <Input
            type="date"
            :label="t('T8T.STARTED_CONVERSATIONS.SINCE')"
            :model-value="filters.since"
            :max="filters.until"
            @update:model-value="value => setDate('since', value)"
          />
          <Input
            type="date"
            :label="t('T8T.STARTED_CONVERSATIONS.UNTIL')"
            :model-value="filters.until"
            :min="filters.since"
            @update:model-value="value => setDate('until', value)"
          />
        </template>
        <span class="pb-2 text-label-small text-n-slate-11">
          {{ filters.since }} — {{ filters.until }}
        </span>
        <Button
          class="ms-auto"
          slate
          faded
          icon="i-lucide-refresh-ccw"
          :label="t('T8T.STARTED_CONVERSATIONS.REFRESH')"
          :is-loading="isLoading"
          @click="fetchReport"
        />
      </section>

      <div v-if="isLoading && !report" class="flex justify-center py-10">
        <Spinner />
      </div>

      <template v-else>
        <div class="grid grid-cols-2 gap-3 md:grid-cols-3 xl:grid-cols-5">
          <div
            class="flex flex-col gap-1 p-4 border rounded-lg border-n-weak bg-n-background"
          >
            <span class="text-label-small text-n-slate-11">
              {{ t('T8T.STARTED_CONVERSATIONS.CARDS.CONVERSATIONS') }}
            </span>
            <span
              class="text-heading-1 text-n-slate-12"
              data-testid="started-total"
            >
              {{ formatNumber(totals.conversations) }}
            </span>
          </div>
          <div
            class="flex flex-col gap-1 p-4 border rounded-lg border-n-weak bg-n-background"
          >
            <span class="text-label-small text-n-slate-11">
              {{ t('T8T.STARTED_CONVERSATIONS.CARDS.CLIENT') }}
            </span>
            <span class="text-heading-1 text-n-slate-12">
              {{ formatNumber(totals.client_initiated) }}
            </span>
          </div>
          <div
            class="flex flex-col gap-1 p-4 border rounded-lg border-n-weak bg-n-background"
          >
            <span class="text-label-small text-n-slate-11">
              {{ t('T8T.STARTED_CONVERSATIONS.CARDS.MARKETING') }}
            </span>
            <span
              class="text-heading-1 text-n-slate-12"
              data-testid="started-marketing"
            >
              {{ formatNumber(totals.marketing_started) }}
            </span>
          </div>
          <div
            class="flex flex-col gap-1 p-4 border rounded-lg border-n-weak bg-n-background"
          >
            <span class="text-label-small text-n-slate-11">
              {{ t('T8T.STARTED_CONVERSATIONS.CARDS.MESSAGES') }}
            </span>
            <span class="text-heading-1 text-n-slate-12">
              {{ formatNumber(totals.billable_messages) }}
            </span>
          </div>
          <div
            class="flex flex-col gap-1 p-4 border rounded-lg border-n-weak bg-n-background"
          >
            <span class="text-label-small text-n-slate-11">
              {{ t('T8T.STARTED_CONVERSATIONS.CARDS.COST') }}
            </span>
            <span
              class="text-heading-1 text-n-slate-12"
              data-testid="started-cost"
            >
              {{ formatCurrency(totals.cost.total, currency) }}
            </span>
            <span class="text-label-small text-n-slate-11">
              {{
                t('T8T.STARTED_CONVERSATIONS.CARDS.AVERAGE', {
                  amount: formatCurrency(
                    totals.average_cost_per_conversation,
                    currency
                  ),
                })
              }}
            </span>
          </div>
        </div>

        <section
          class="flex flex-col gap-3 p-4 border rounded-lg border-n-weak bg-n-background"
        >
          <div>
            <h2 class="text-heading-3 text-n-slate-12">
              {{ t('T8T.STARTED_CONVERSATIONS.BREAKDOWN.TITLE') }}
            </h2>
            <p class="mt-1 mb-0 text-label-small text-n-slate-11">
              {{ t('T8T.STARTED_CONVERSATIONS.BREAKDOWN.DESCRIPTION') }}
            </p>
          </div>
          <div class="overflow-x-auto">
            <table class="w-full text-body-main">
              <thead>
                <tr
                  class="text-label-small text-n-slate-11 border-b border-n-weak"
                >
                  <th class="py-2 pe-4 font-medium text-start">
                    {{ t('T8T.STARTED_CONVERSATIONS.BREAKDOWN.CONCEPT') }}
                  </th>
                  <th class="py-2 px-2 font-medium text-end">
                    {{ t('T8T.STARTED_CONVERSATIONS.BREAKDOWN.MESSAGES') }}
                  </th>
                  <th class="py-2 px-2 font-medium text-end">
                    {{ t('T8T.STARTED_CONVERSATIONS.BREAKDOWN.RATE') }}
                  </th>
                  <th class="py-2 ps-2 font-medium text-end">
                    {{ t('T8T.STARTED_CONVERSATIONS.BREAKDOWN.COST') }}
                  </th>
                </tr>
              </thead>
              <tbody>
                <tr
                  v-for="row in costRows"
                  :key="row.key"
                  class="border-b border-n-weak last:border-b-0"
                >
                  <td class="py-2 pe-4 text-n-slate-12">
                    {{
                      t(
                        `T8T.STARTED_CONVERSATIONS.CATEGORIES.${row.key.toUpperCase()}`
                      )
                    }}
                    <span
                      v-if="row.key === 'service'"
                      class="block text-label-small text-n-slate-11"
                    >
                      {{
                        t('T8T.STARTED_CONVERSATIONS.BREAKDOWN.SERVICE_NOTE', {
                          free: formatNumber(row.free),
                          total: formatNumber(row.total),
                        })
                      }}
                    </span>
                  </td>
                  <td class="py-2 px-2 text-end text-n-slate-12">
                    {{ formatNumber(row.count) }}
                  </td>
                  <td class="py-2 px-2 text-end text-n-slate-11">
                    {{ formatCurrency(row.rate, currency) }}
                  </td>
                  <td class="py-2 ps-2 text-end text-n-slate-12">
                    {{ formatCurrency(row.cost, currency) }}
                  </td>
                </tr>
              </tbody>
              <tfoot>
                <tr class="font-medium border-t border-n-weak">
                  <td class="py-2 pe-4 text-n-slate-12">
                    {{ t('T8T.STARTED_CONVERSATIONS.BREAKDOWN.TOTAL') }}
                  </td>
                  <td class="py-2 px-2 text-end text-n-slate-12">
                    {{ formatNumber(totals.billable_messages) }}
                  </td>
                  <td />
                  <td class="py-2 ps-2 text-end text-n-slate-12">
                    {{ formatCurrency(totals.cost.total, currency) }}
                  </td>
                </tr>
              </tfoot>
            </table>
          </div>
        </section>

        <section
          v-if="inboxRows.length"
          class="flex flex-col gap-3 p-4 border rounded-lg border-n-weak bg-n-background"
        >
          <h2 class="text-heading-3 text-n-slate-12">
            {{ t('T8T.STARTED_CONVERSATIONS.INBOXES.TITLE') }}
          </h2>
          <div class="overflow-x-auto">
            <table class="w-full text-body-main">
              <thead>
                <tr
                  class="text-label-small text-n-slate-11 border-b border-n-weak"
                >
                  <th class="py-2 pe-4 font-medium text-start">
                    {{ t('T8T.STARTED_CONVERSATIONS.INBOXES.NUMBER') }}
                  </th>
                  <th class="py-2 px-2 font-medium text-end">
                    {{ t('T8T.STARTED_CONVERSATIONS.INBOXES.CONVERSATIONS') }}
                  </th>
                  <th class="py-2 px-2 font-medium text-end">
                    {{ t('T8T.STARTED_CONVERSATIONS.INBOXES.CLIENT') }}
                  </th>
                  <th class="py-2 px-2 font-medium text-end">
                    {{ t('T8T.STARTED_CONVERSATIONS.INBOXES.MARKETING') }}
                  </th>
                  <th class="py-2 ps-2 font-medium text-end">
                    {{ t('T8T.STARTED_CONVERSATIONS.INBOXES.COST') }}
                  </th>
                </tr>
              </thead>
              <tbody>
                <tr
                  v-for="inbox in inboxRows"
                  :key="inbox.id"
                  class="border-b border-n-weak last:border-b-0"
                >
                  <td class="py-2 pe-4 text-n-slate-12">
                    {{ inbox.name }}
                    <span class="block text-label-small text-n-slate-11">
                      {{ inbox.phone_number }}
                    </span>
                  </td>
                  <td class="py-2 px-2 text-end text-n-slate-12">
                    {{ formatNumber(inbox.conversations) }}
                  </td>
                  <td class="py-2 px-2 text-end text-n-slate-12">
                    {{ formatNumber(inbox.client_initiated) }}
                  </td>
                  <td class="py-2 px-2 text-end text-n-slate-12">
                    {{ formatNumber(inbox.marketing_started) }}
                  </td>
                  <td class="py-2 ps-2 text-end text-n-slate-12">
                    {{ formatCurrency(inbox.cost.total, currency) }}
                  </td>
                </tr>
              </tbody>
            </table>
          </div>
        </section>

        <section
          class="p-4 border rounded-lg border-n-amber-8/40 bg-n-amber-9/10"
        >
          <h2 class="text-heading-3 text-n-amber-11">
            {{ t('T8T.STARTED_CONVERSATIONS.NOTE.TITLE') }}
          </h2>
          <ul
            class="mt-2 mb-0 list-disc space-y-1 ps-5 text-label-small text-n-amber-11"
          >
            <li>{{ t('T8T.STARTED_CONVERSATIONS.NOTE.PER_MESSAGE') }}</li>
            <li>{{ t('T8T.STARTED_CONVERSATIONS.NOTE.FREE_SERVICE') }}</li>
            <li>
              {{
                t('T8T.STARTED_CONVERSATIONS.NOTE.ARGENTINA_RATES', {
                  marketing: formatCurrency(
                    pricing.marketing_message_cost,
                    currency
                  ),
                  service: formatCurrency(
                    pricing.service_message_cost,
                    currency
                  ),
                })
              }}
            </li>
            <li>
              {{ t('T8T.STARTED_CONVERSATIONS.NOTE.NO_CONVERSATION_RATE') }}
            </li>
            <li>{{ t('T8T.STARTED_CONVERSATIONS.NOTE.APPROXIMATE') }}</li>
          </ul>
        </section>
      </template>
    </div>
  </div>
</template>
