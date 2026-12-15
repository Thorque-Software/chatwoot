import { computed } from 'vue';
import { useI18n } from 'vue-i18n';

export function useMetricLabels() {
  const { t } = useI18n();

  return computed(() => ({
    conversations_attended: t('T8T.PANEL.METRICS.CONVERSATIONS_ATTENDED'),
    messages_sent: t('T8T.PANEL.METRICS.MESSAGES_SENT'),
    assignments: t('T8T.PANEL.METRICS.ASSIGNMENTS'),
    first_response_median: t('T8T.PANEL.METRICS.FIRST_RESPONSE_MEDIAN'),
    windows_closed: t('T8T.PANEL.METRICS.WINDOWS_CLOSED'),
    sales: t('T8T.PANEL.METRICS.SALES'),
  }));
}
