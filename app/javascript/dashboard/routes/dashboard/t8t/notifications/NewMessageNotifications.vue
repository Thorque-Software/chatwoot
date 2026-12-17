<script setup>
import { computed, onBeforeUnmount, onMounted, ref, watch } from 'vue';
import { useRouter } from 'vue-router';
import { useI18n } from 'vue-i18n';
import { useMapGetter, useStore } from 'dashboard/composables/store';
import { useT8tFeatures } from '../composables/useT8tFeatures';
import {
  ensurePushSubscription,
  registerNotificationServiceWorker,
  requestPermissionOnFirstInteraction,
  showNewMessageNotification,
  subscribeNewMessages,
} from './newMessageNotifications';
import { applyUnreadIndicators } from './unreadIndicators';

const router = useRouter();
const store = useStore();
const { t } = useI18n();
const { features, newMessageNotifications, fetchFeatures } = useT8tFeatures();
const conversationStats = useMapGetter('conversationStats/getStats');

const baseTitle = document.title;
const pushActive = ref(false);
let unsubscribe = null;

const unreadCount = computed(() => {
  const conversations = store.state.conversations?.allConversations || [];
  if (!conversations.length) {
    return Number(conversationStats.value?.unreadCount) || 0;
  }
  try {
    return store.getters.getUnreadChats({ status: 'open' }).length;
  } catch (_) {
    return Number(conversationStats.value?.unreadCount) || 0;
  }
});

const refreshIndicators = () => {
  if (newMessageNotifications.value?.enabled) {
    applyUnreadIndicators({ baseTitle, count: unreadCount.value });
  } else {
    applyUnreadIndicators({ baseTitle, count: 0 });
  }
};

const setupPush = async () => {
  const subscription = await ensurePushSubscription();
  pushActive.value = Boolean(subscription);
};

watch(
  newMessageNotifications,
  config => {
    if (!config?.enabled) return;
    registerNotificationServiceWorker();
    requestPermissionOnFirstInteraction(() => {
      setupPush();
    });
  },
  { immediate: true }
);

watch([newMessageNotifications, unreadCount], refreshIndicators, {
  immediate: true,
});

onMounted(() => {
  if (!features.value) fetchFeatures();
  document.addEventListener('visibilitychange', refreshIndicators);
  unsubscribe = subscribeNewMessages(data => {
    showNewMessageNotification(data, {
      store,
      router,
      t,
      config: newMessageNotifications.value,
      skipIfPushActive: pushActive.value,
    });
  });
});

onBeforeUnmount(() => {
  if (unsubscribe) unsubscribe();
  document.removeEventListener('visibilitychange', refreshIndicators);
  applyUnreadIndicators({ baseTitle, count: 0 });
});
</script>

<template>
  <span class="hidden" aria-hidden="true" />
</template>
