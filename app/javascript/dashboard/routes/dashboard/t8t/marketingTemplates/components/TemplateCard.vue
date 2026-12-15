<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';

const props = defineProps({
  template: { type: Object, required: true },
});

const { t } = useI18n();

const STATUS_KEYS = {
  APPROVED: 'APPROVED',
  PENDING: 'PENDING',
  REJECTED: 'REJECTED',
  PAUSED: 'PAUSED',
  DISABLED: 'DISABLED',
  LIMIT_EXCEEDED: 'LIMIT_EXCEEDED',
  IN_APPEAL: 'IN_APPEAL',
  PENDING_DELETION: 'PENDING_DELETION',
  DELETED: 'DELETED',
  ARCHIVED: 'ARCHIVED',
};

const component = type =>
  (props.template.components || []).find(item => item.type === type);

const header = computed(() => component('HEADER'));
const body = computed(() => component('BODY'));
const footer = computed(() => component('FOOTER'));
const buttons = computed(() => component('BUTTONS')?.buttons || []);
const statusKey = computed(
  () => STATUS_KEYS[String(props.template.status || '').toUpperCase()]
);
const statusLabel = computed(() =>
  statusKey.value
    ? t(`T8T.MARKETING_TEMPLATES.STATUSES.${statusKey.value}`)
    : props.template.status
);
const statusClass = computed(() => {
  const status = String(props.template.status || '').toUpperCase();
  if (status === 'APPROVED')
    return 'bg-n-teal-9/10 text-n-teal-11 border-n-teal-8/30';
  if (status === 'REJECTED')
    return 'bg-n-ruby-9/10 text-n-ruby-11 border-n-ruby-8/30';
  if (status === 'PENDING')
    return 'bg-n-amber-9/10 text-n-amber-11 border-n-amber-8/30';
  return 'bg-n-alpha-2 text-n-slate-11 border-n-weak';
});
const buttonLabel = button => {
  if (button.type === 'COPY_CODE') {
    return t('T8T.MARKETING_TEMPLATES.BUTTON_TYPES.COPY_CODE');
  }
  return button.text || button.type;
};
</script>

<template>
  <article
    class="rounded-lg border border-n-weak bg-n-background p-4"
    data-testid="meta-template-card"
  >
    <header class="flex flex-wrap items-start justify-between gap-2">
      <div class="min-w-0">
        <h3 class="break-all text-heading-3 text-n-slate-12">
          {{ template.name }}
        </h3>
        <p class="mt-1 mb-0 text-label-small text-n-slate-11">
          {{ template.language }} · {{ template.category }} ·
          {{ template.parameter_format || 'POSITIONAL' }}
        </p>
      </div>
      <span
        class="inline-flex shrink-0 rounded border px-2 py-0.5 text-label-small font-medium"
        :class="statusClass"
      >
        {{ statusLabel }}
      </span>
    </header>

    <div class="mt-3 flex flex-col gap-2 text-body-main text-n-slate-12">
      <p v-if="header" class="mb-0 font-medium">
        {{ header.text || header.format }}
      </p>
      <p v-if="body" class="mb-0 whitespace-pre-wrap break-words">
        {{ body.text }}
      </p>
      <p v-if="footer" class="mb-0 text-label-small text-n-slate-11">
        {{ footer.text }}
      </p>
      <div v-if="buttons.length" class="flex flex-wrap gap-1">
        <span
          v-for="(button, index) in buttons"
          :key="`${button.type}-${index}`"
          class="rounded bg-n-alpha-2 px-2 py-1 text-label-small text-n-slate-11"
        >
          {{ buttonLabel(button) }}
        </span>
      </div>
    </div>

    <p
      v-if="template.rejected_reason && template.rejected_reason !== 'NONE'"
      class="mt-3 mb-0 text-label-small text-n-ruby-11"
    >
      {{ t('T8T.MARKETING_TEMPLATES.REJECTED_REASON') }}
      {{ template.rejected_reason }}
    </p>
    <p
      v-if="String(template.status).toUpperCase() === 'APPROVED'"
      class="mt-3 mb-0 text-label-small text-n-teal-11"
      data-testid="template-approved-hint"
    >
      {{ t('T8T.MARKETING_TEMPLATES.APPROVED_HINT') }}
    </p>
    <p
      v-else-if="String(template.status).toUpperCase() === 'PENDING'"
      class="mt-3 mb-0 text-label-small text-n-amber-11"
    >
      {{ t('T8T.MARKETING_TEMPLATES.PENDING_HINT') }}
    </p>
  </article>
</template>
