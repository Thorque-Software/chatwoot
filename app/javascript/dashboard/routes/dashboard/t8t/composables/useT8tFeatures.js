import { ref, computed } from 'vue';
import T8tFeaturesAPI from '../api/features';

// Estado compartido: el sidebar y las pantallas T8t leen los mismos flags
const features = ref(null);

export function useT8tFeatures() {
  const fetchFeatures = async () => {
    try {
      const { data } = await T8tFeaturesAPI.get();
      features.value = data;
    } catch (error) {
      features.value = null;
    }
  };

  return {
    features,
    fetchFeatures,
    timezone: computed(() => features.value?.timezone),
    isAgentPanelEnabled: computed(() =>
      Boolean(features.value?.agent_panel?.enabled)
    ),
    isPostSaleVisible: computed(() =>
      Boolean(
        features.value?.post_sale?.enabled ||
          features.value?.post_sale?.has_records
      )
    ),
    isFunnelEnabled: computed(() =>
      Boolean(features.value?.agent_panel?.funnel_enabled)
    ),
    hideNativeReports: computed(() =>
      Boolean(
        features.value?.agent_panel?.enabled &&
          features.value?.agent_panel?.hide_native_reports
      )
    ),
    isUnreadTabEnabled: computed(() =>
      Boolean(features.value?.unread_tab?.enabled)
    ),
    newMessageNotifications: computed(
      () => features.value?.new_message_notifications || { enabled: false }
    ),
    isMarketingTemplatesEnabled: computed(() =>
      Boolean(features.value?.marketing_templates?.enabled)
    ),
    isStartedConversationsEnabled: computed(() =>
      Boolean(features.value?.started_conversations?.enabled)
    ),
    isSendContactsEnabled: computed(() =>
      Boolean(features.value?.send_contacts?.enabled)
    ),
  };
}
