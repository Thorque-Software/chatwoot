import { computed } from 'vue';
import { useI18n } from 'vue-i18n';

export const useCommercialLabels = () => {
  const { t } = useI18n();
  return computed(() => ({
    received: t('T8T.PANEL.FUNNEL.METRICS.RECEIVED'),
    bot: t('T8T.PANEL.FUNNEL.METRICS.BOT'),
    unassigned: t('T8T.PANEL.FUNNEL.METRICS.UNASSIGNED'),
    pending: t('T8T.PANEL.FUNNEL.METRICS.PENDING'),
    attended: t('T8T.PANEL.FUNNEL.METRICS.ATTENDED'),
    in_progress: t('T8T.PANEL.FUNNEL.METRICS.IN_PROGRESS'),
    won: t('T8T.PANEL.FUNNEL.METRICS.WON'),
    lost: t('T8T.PANEL.FUNNEL.METRICS.LOST'),
    inactive: t('T8T.PANEL.FUNNEL.METRICS.INACTIVE'),
    unknown: t('T8T.PANEL.FUNNEL.METRICS.UNKNOWN'),
    overdue: t('T8T.PANEL.FUNNEL.METRICS.OVERDUE'),
    abandoned: t('T8T.PANEL.FUNNEL.METRICS.ABANDONED'),
    assigned: t('T8T.PANEL.FUNNEL.METRICS.ASSIGNED'),
    repeat_sales: t('T8T.PANEL.FUNNEL.METRICS.REPEAT_SALES'),
    post_sale_replies: t('T8T.PANEL.FUNNEL.METRICS.POST_SALE_REPLIES'),
    post_sale_issues: t('T8T.PANEL.FUNNEL.METRICS.POST_SALE_ISSUES'),
  }));
};
