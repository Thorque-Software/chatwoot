<script setup>
import { onBeforeUnmount, onMounted, watch } from 'vue';
import { useRouter } from 'vue-router';
import { useI18n } from 'vue-i18n';
import { useStore } from 'dashboard/composables/store';
import { useArroyoFeatures } from '../composables/useArroyoFeatures';
import {
  requestPermissionOnFirstInteraction,
  showNewMessageNotification,
  subscribeNewMessages,
} from './newMessageNotifications';

const router = useRouter();
const store = useStore();
const { t } = useI18n();
const { features, newMessageNotifications, fetchFeatures } =
  useArroyoFeatures();

let unsubscribe = null;

watch(
  newMessageNotifications,
  config => {
    if (config?.enabled) requestPermissionOnFirstInteraction();
  },
  { immediate: true }
);

onMounted(() => {
  if (!features.value) fetchFeatures();
  unsubscribe = subscribeNewMessages(data => {
    showNewMessageNotification(data, {
      store,
      router,
      t,
      config: newMessageNotifications.value,
    });
  });
});

onBeforeUnmount(() => {
  if (unsubscribe) unsubscribe();
});
</script>

<template>
  <span class="hidden" aria-hidden="true" />
</template>
