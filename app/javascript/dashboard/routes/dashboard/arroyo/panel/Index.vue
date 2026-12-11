<script setup>
import { ref, computed, watch, onMounted } from 'vue';
import { useRoute, useRouter } from 'vue-router';
import { useI18n } from 'vue-i18n';
import { useStore, useMapGetter } from 'dashboard/composables/store';
import { useAlert } from 'dashboard/composables';
import { downloadCsvFile } from 'dashboard/helper/downloadHelper';
import Button from 'dashboard/components-next/button/Button.vue';
import TabBar from 'dashboard/components-next/tabbar/TabBar.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import ArroyoAgentPanelAPI from '../api/agentPanel';
import { useArroyoFeatures } from '../composables/useArroyoFeatures';
import PanelFilters from './components/PanelFilters.vue';
import ActivityTab from './components/ActivityTab.vue';
import FunnelTab from './components/FunnelTab.vue';
import FunnelBoard from './components/board/FunnelBoard.vue';
import WindowsTab from './components/WindowsTab.vue';
import PostSaleTab from './components/PostSaleTab.vue';
import CommercialFollowUpsTab from './components/CommercialFollowUpsTab.vue';
import ConversationsDrawer from './components/ConversationsDrawer.vue';
import {
  DATE_PRESETS,
  DEFAULT_PRESET,
  GROUP_BY_OPTIONS,
  TABS,
} from './constants';
import { todayIn, presetRange, periodRange, parseIds } from './helpers';
import { useMetricLabels } from './useMetricLabels';

const { t } = useI18n();
const metricLabels = useMetricLabels();
const route = useRoute();
const router = useRouter();
const store = useStore();
const { features, timezone, fetchFeatures } = useArroyoFeatures();

const agents = useMapGetter('agents/getAgents');
const inboxes = useMapGetter('inboxes/getInboxes');
const currentRole = useMapGetter('getCurrentRole');

const report = ref(null);
const windows = ref(null);
const isLoading = ref(false);
const filterResetKey = ref(0);
const funnelTab = ref(null);
const funnelBoard = ref(null);
const drawer = ref({
  open: false,
  title: '',
  subtitle: '',
  conversations: [],
  count: 0,
  isLoading: false,
});

const agentOptions = computed(() =>
  agents.value.map(agent => ({ id: agent.id, name: agent.name }))
);

const showAgentFilter = computed(
  () =>
    currentRole.value === 'administrator' ||
    !features.value?.agent_panel?.agents_see_only_own
);

// Los filtros viven en la URL para poder compartir el link
const filters = computed(() => {
  const { query } = route;
  const isPostSale =
    route.meta.arroyoTab === 'post_sale' || query.tab === 'post_sale';
  let preset = isPostSale ? 'all' : DEFAULT_PRESET;
  if (DATE_PRESETS.includes(query.preset)) preset = query.preset;
  if (isPostSale && query.preset === 'all') preset = 'all';
  const range =
    preset === 'custom' && query.since && query.until
      ? { since: query.since, until: query.until }
      : presetRange(preset, todayIn(timezone.value));
  return {
    preset,
    ...range,
    groupBy: GROUP_BY_OPTIONS.includes(query.group_by) ? query.group_by : 'day',
    userIds: parseIds(query.user_ids),
    inboxIds: parseIds(query.inbox_ids),
  };
});

const showPostSale = computed(() =>
  Boolean(
    features.value?.post_sale?.enabled || features.value?.post_sale?.has_records
  )
);

const showFunnel = computed(() =>
  Boolean(features.value?.agent_panel?.funnel_enabled)
);

const showBoard = computed(
  () => showFunnel.value && Boolean(features.value?.funnel_board?.enabled)
);

const inboxOptions = computed(() => {
  // Con el embudo del panel, el filtro por número muestra los números configurados y su nombre.
  const configured = showBoard.value ? features.value.funnel_board.inboxes : [];
  if (configured?.length)
    return configured.map(inbox => ({ id: inbox.id, name: inbox.name }));
  return inboxes.value.map(inbox => ({ id: inbox.id, name: inbox.name }));
});

const showCommercialFollowUps = computed(
  () => showFunnel.value && currentRole.value === 'administrator'
);

const activeTab = computed(() => {
  // Los enlaces anteriores con ?tab= siguen funcionando.
  const tab =
    route.name === 'arroyo_agent_panel'
      ? route.query.tab || 'activity'
      : route.meta.arroyoTab || 'activity';
  const isAvailable =
    (tab !== 'post_sale' || showPostSale.value) &&
    (tab !== 'follow_ups' || showCommercialFollowUps.value);
  return TABS.includes(tab) && isAvailable ? tab : 'activity';
});
const pageHeadings = computed(() => ({
  activity: {
    title: t('ARROYO.PANEL.TITLE'),
    description: showFunnel.value
      ? t('ARROYO.PANEL.FUNNEL.DESCRIPTION')
      : t('ARROYO.PANEL.DESCRIPTION'),
  },
  windows: {
    title: t('ARROYO.PANEL.PAGES.WINDOWS.TITLE'),
    description: t('ARROYO.PANEL.PAGES.WINDOWS.DESCRIPTION'),
  },
  post_sale: {
    title: t('ARROYO.PANEL.PAGES.POST_SALE.TITLE'),
    description: t('ARROYO.PANEL.PAGES.POST_SALE.DESCRIPTION'),
  },
  follow_ups: {
    title: t('ARROYO.PANEL.PAGES.FOLLOW_UPS.TITLE'),
    description: t('ARROYO.PANEL.PAGES.FOLLOW_UPS.DESCRIPTION'),
  },
}));
const pageTitle = computed(() => pageHeadings.value[activeTab.value].title);
const pageDescription = computed(
  () => pageHeadings.value[activeTab.value].description
);
const changeTab = tab => {
  const names = {
    activity: 'arroyo_agent_panel',
    follow_ups: 'arroyo_follow_ups',
    windows: 'arroyo_windows',
    post_sale: 'arroyo_post_sale',
  };
  router.push({
    name: names[tab.key],
    params: route.params,
    query: {
      ...route.query,
      tab: undefined,
      preset: route.query.preset === 'all' ? undefined : route.query.preset,
    },
  });
};

const tabs = computed(() => [
  { key: 'activity', label: t('ARROYO.PANEL.TABS.ACTIVITY') },
  ...(showCommercialFollowUps.value
    ? [{ key: 'follow_ups', label: t('ARROYO.PANEL.TABS.FOLLOW_UPS') }]
    : []),
  { key: 'windows', label: t('ARROYO.PANEL.TABS.WINDOWS') },
  ...(showPostSale.value
    ? [{ key: 'post_sale', label: t('ARROYO.PANEL.TABS.POST_SALE') }]
    : []),
]);

const apiParams = computed(() => ({
  since: filters.value.since,
  until: filters.value.until,
  group_by: filters.value.groupBy,
  user_ids: filters.value.userIds.length ? filters.value.userIds : undefined,
  inbox_ids: filters.value.inboxIds.length ? filters.value.inboxIds : undefined,
}));

const postSaleParams = computed(() => ({
  since: filters.value.preset === 'all' ? undefined : apiParams.value.since,
  until: filters.value.preset === 'all' ? undefined : apiParams.value.until,
  user_ids: apiParams.value.user_ids,
  inbox_ids: apiParams.value.inbox_ids,
}));

const updateQuery = changes => {
  router.replace({ query: { ...route.query, ...changes } });
};

const clearPurchaseFilters = () => {
  filterResetKey.value += 1;
  updateQuery({
    preset: 'all',
    since: undefined,
    until: undefined,
    user_ids: undefined,
    inbox_ids: undefined,
  });
};
const onFiltersChange = changes => {
  const next = { ...filters.value, ...changes };
  updateQuery({
    preset: next.preset,
    since: next.preset === 'custom' ? next.since : undefined,
    until: next.preset === 'custom' ? next.until : undefined,
    group_by: next.groupBy,
    user_ids: next.userIds.join(',') || undefined,
    inbox_ids: next.inboxIds.join(',') || undefined,
  });
};

const alertError = error => {
  const errors = error?.response?.data?.errors;
  useAlert(errors?.length ? errors.join(', ') : t('ARROYO.PANEL.API.ERROR'));
};

const fetchActiveTab = async () => {
  if (['post_sale', 'follow_ups'].includes(activeTab.value)) return;
  if (activeTab.value === 'activity' && showFunnel.value) return;
  isLoading.value = true;
  try {
    if (activeTab.value === 'windows') {
      const { data } = await ArroyoAgentPanelAPI.getWindows({
        user_ids: apiParams.value.user_ids,
        inbox_ids: apiParams.value.inbox_ids,
      });
      windows.value = data;
    } else {
      const { data } = await ArroyoAgentPanelAPI.getReport(apiParams.value);
      report.value = data;
    }
  } catch (error) {
    alertError(error);
  } finally {
    isLoading.value = false;
  }
};

const openDrillDown = async ({ metric, userId, period }) => {
  const range = period
    ? periodRange(period, filters.value.groupBy, filters.value)
    : { since: filters.value.since, until: filters.value.until };
  const agent = report.value.agents.find(item => item.id === userId);
  drawer.value = {
    open: true,
    title: metricLabels.value[metric],
    subtitle: t('ARROYO.PANEL.DRAWER.SUBTITLE', {
      agent: agent ? agent.name : t('ARROYO.PANEL.DRAWER.ALL_AGENTS'),
      since: range.since,
      until: range.until,
    }),
    conversations: [],
    count: 0,
    isLoading: true,
  };
  try {
    const { data } = await ArroyoAgentPanelAPI.getConversations({
      ...apiParams.value,
      ...range,
      metric,
      user_ids: userId ? [userId] : apiParams.value.user_ids,
    });
    drawer.value = { ...drawer.value, ...data };
  } catch (error) {
    alertError(error);
  } finally {
    drawer.value.isLoading = false;
  }
};

const exportCsv = async () => {
  if (showBoard.value) {
    await funnelBoard.value?.exportCsv?.();
    return;
  }
  if (showFunnel.value) {
    await funnelTab.value?.exportCsv?.();
    return;
  }
  try {
    const { data } = await ArroyoAgentPanelAPI.exportReport(apiParams.value);
    downloadCsvFile(
      `panel_vendedores_${filters.value.since}_${filters.value.until}.csv`,
      data
    );
  } catch (error) {
    alertError(error);
  }
};

watch([apiParams, activeTab, showFunnel], () => {
  if (timezone.value) fetchActiveTab();
});

onMounted(async () => {
  store.dispatch('agents/get');
  if (!features.value) await fetchFeatures();
  if (timezone.value) fetchActiveTab();
});
</script>

<template>
  <!-- Keep absolutely positioned accessible captions inside the panel's scroll area. -->
  <div
    class="relative w-full min-w-0 px-4 md:px-6 overflow-auto bg-n-surface-1"
  >
    <div
      class="mx-auto flex min-w-0 flex-col gap-5 pb-12"
      :class="
        activeTab === 'activity' && showFunnel ? 'max-w-7xl' : 'max-w-6xl'
      "
    >
      <header class="flex flex-wrap items-start justify-between gap-4 pt-6">
        <div class="flex flex-col gap-2">
          <h1 class="text-heading-1 text-n-slate-12">
            {{ pageTitle }}
          </h1>
          <p class="mb-0 text-body-main text-n-slate-11">
            {{ pageDescription }}
          </p>
        </div>
        <Button
          v-if="activeTab === 'activity'"
          icon="i-lucide-download"
          slate
          faded
          sm
          :label="t('ARROYO.PANEL.EXPORT')"
          :aria-label="t('ARROYO.PANEL.EXPORT')"
          :disabled="
            showBoard
              ? !funnelBoard?.ready || funnelBoard.exporting
              : showFunnel && (!funnelTab?.ready || funnelTab.exporting)
          "
          @click="exportCsv"
        >
          <span class="sr-only sm:not-sr-only">{{
            t('ARROYO.PANEL.EXPORT')
          }}</span>
        </Button>
      </header>

      <TabBar
        :tabs="tabs"
        :initial-active-tab="tabs.findIndex(tab => tab.key === activeTab)"
        @tab-changed="changeTab"
      />

      <PanelFilters
        v-if="activeTab !== 'follow_ups'"
        :filters="filters"
        :agent-options="agentOptions"
        :inbox-options="inboxOptions"
        :show-agent-filter="
          activeTab === 'post_sale'
            ? currentRole === 'administrator'
            : showAgentFilter
        "
        :show-date-filters="activeTab !== 'windows'"
        :show-all-dates="activeTab === 'post_sale'"
        :show-group-by="activeTab === 'activity' && !showFunnel"
        :compact="activeTab === 'activity' && showFunnel"
        @change="onFiltersChange"
        @clear="
          activeTab === 'activity'
            ? onFiltersChange({
                preset: DEFAULT_PRESET,
                userIds: [],
                inboxIds: [],
              })
            : clearPurchaseFilters()
        "
      />

      <template v-if="activeTab === 'activity'">
        <FunnelBoard
          v-if="showBoard"
          ref="funnelBoard"
          :params="apiParams"
          :seller-ids="features?.agent_panel?.seller_ids || []"
        />
        <FunnelTab
          v-else-if="showFunnel"
          ref="funnelTab"
          :params="apiParams"
          :show-post-sale="showPostSale"
          :show-export="false"
          :seller-ids="features?.agent_panel?.seller_ids || []"
          @group-changed="groupBy => onFiltersChange({ groupBy })"
        />
        <div v-else-if="!report" class="flex justify-center py-10">
          <Spinner />
        </div>
        <ActivityTab
          v-else
          :report="report"
          :class="{ 'opacity-60': isLoading }"
          @drill-down="openDrillDown"
        />
      </template>
      <WindowsTab
        v-else-if="activeTab === 'windows'"
        :windows="windows"
        :is-loading="isLoading"
      />
      <CommercialFollowUpsTab
        v-else-if="activeTab === 'follow_ups'"
        :timezone="timezone"
        :send-hour="features?.follow_up?.send_hour ?? 10"
      />
      <template v-else>
        <p
          v-if="
            features?.post_sale?.has_records && !features?.post_sale?.enabled
          "
          class="mb-0 p-3 rounded-lg bg-n-solid-2 text-body-main text-n-slate-11"
          data-testid="post-sale-disabled"
        >
          {{ t('ARROYO.PANEL.POST_SALE.DISABLED_HISTORY') }}
        </p>
        <PostSaleTab
          :params="postSaleParams"
          :filter-reset-key="filterResetKey"
          :timezone="timezone"
          :agents="agentOptions"
        />
      </template>
    </div>

    <ConversationsDrawer
      v-model:open="drawer.open"
      :title="drawer.title"
      :subtitle="drawer.subtitle"
      :conversations="drawer.conversations"
      :count="drawer.count"
      :is-loading="drawer.isLoading"
    />
  </div>
</template>
