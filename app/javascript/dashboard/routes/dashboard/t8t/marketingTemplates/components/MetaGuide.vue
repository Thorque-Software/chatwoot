<script setup>
import { computed } from 'vue';
import { useI18n } from 'vue-i18n';

const { t } = useI18n();

const sections = computed(() => [
  {
    key: 'NAME',
    items: [
      t('T8T.MARKETING_TEMPLATES.GUIDE.NAME_LENGTH'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.NAME_CHARS'),
    ],
  },
  {
    key: 'CATEGORY',
    items: [
      t('T8T.MARKETING_TEMPLATES.GUIDE.CATEGORY_FIXED'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.CATEGORY_REVIEW'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.CATEGORY_PRICING'),
    ],
  },
  {
    key: 'LANGUAGE',
    items: [t('T8T.MARKETING_TEMPLATES.GUIDE.LANGUAGE_CODE')],
  },
  {
    key: 'HEADER',
    items: [
      t('T8T.MARKETING_TEMPLATES.GUIDE.HEADER_OPTIONAL'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.HEADER_NO_VARIABLES'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.HEADER_TEXT_ONLY'),
    ],
  },
  {
    key: 'BODY',
    items: [
      t('T8T.MARKETING_TEMPLATES.GUIDE.BODY_REQUIRED'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.BODY_VARIABLES_POSITIONAL'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.BODY_VARIABLES_NAMED'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.BODY_EDGE'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.BODY_EXAMPLES'),
    ],
  },
  {
    key: 'FOOTER',
    items: [
      t('T8T.MARKETING_TEMPLATES.GUIDE.FOOTER_OPTIONAL'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.FOOTER_NO_VARIABLES'),
    ],
  },
  {
    key: 'BUTTONS',
    items: [
      t('T8T.MARKETING_TEMPLATES.GUIDE.BUTTONS_TOTAL'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.BUTTONS_TYPES'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.BUTTONS_GROUPING'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.BUTTONS_TEXT'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.BUTTONS_URL'),
    ],
  },
  {
    key: 'REVIEW',
    items: [
      t('T8T.MARKETING_TEMPLATES.GUIDE.REVIEW_TIME'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.REVIEW_REJECTIONS'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.REVIEW_OPT_OUT'),
    ],
  },
  {
    key: 'SENDING',
    items: [
      t('T8T.MARKETING_TEMPLATES.GUIDE.SENDING_APPROVED'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.SENDING_WINDOW'),
      t('T8T.MARKETING_TEMPLATES.GUIDE.SENDING_REFRESH'),
    ],
  },
]);
</script>

<template>
  <aside
    class="rounded-lg border border-n-weak bg-n-background p-4"
    data-testid="meta-template-guide"
  >
    <div class="mb-3">
      <h2 class="text-heading-3 text-n-slate-12">
        {{ t('T8T.MARKETING_TEMPLATES.GUIDE.TITLE') }}
      </h2>
      <p class="mt-1 mb-0 text-label-small text-n-slate-11">
        {{ t('T8T.MARKETING_TEMPLATES.GUIDE.DESCRIPTION') }}
      </p>
    </div>
    <div class="flex flex-col gap-3">
      <section v-for="section in sections" :key="section.key">
        <h3 class="text-label-small font-medium text-n-slate-12">
          {{ t(`T8T.MARKETING_TEMPLATES.GUIDE.SECTIONS.${section.key}`) }}
        </h3>
        <ul
          class="mt-1 mb-0 list-disc space-y-1 ps-5 text-label-small text-n-slate-11"
        >
          <li v-for="item in section.items" :key="item">
            {{ item }}
          </li>
        </ul>
      </section>
    </div>
  </aside>
</template>
