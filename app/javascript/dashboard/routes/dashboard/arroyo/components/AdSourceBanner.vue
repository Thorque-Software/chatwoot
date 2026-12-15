<script setup>
import { computed, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';

const props = defineProps({
  conversationAttributes: { type: Object, default: () => ({}) },
});

const { t } = useI18n();
const expanded = ref(false);

const attrs = computed(() => props.conversationAttributes || {});
const adBody = computed(() => attrs.value.ad_body || '');
const adMeta = computed(() =>
  [attrs.value.ad_campaign_name, attrs.value.ad_adset_name, attrs.value.ad_name]
    .filter(Boolean)
    .join(' · ')
);
const isLongBody = computed(
  () => adBody.value.length > 220 || adBody.value.includes('\n')
);

watch(
  () => attrs.value.ad_id,
  () => {
    expanded.value = false;
  }
);
</script>

<template>
  <div>
    <div
      v-if="attrs.ad_source"
      class="mx-2 mt-2 rounded-xl border border-n-weak bg-n-solid-2 px-3 py-2.5"
    >
      <div class="flex items-start gap-2.5">
        <span
          class="i-lucide-megaphone mt-0.5 size-4 shrink-0 text-n-slate-11"
        />
        <div class="flex flex-col flex-1 min-w-0 gap-1">
          <div class="flex flex-wrap items-center gap-x-2 gap-y-1">
            <span class="text-xs font-medium text-n-slate-11">
              {{ t('ARROYO.AD_SOURCE.TITLE') }}
            </span>
            <span
              v-if="attrs.ad_headline"
              class="text-sm font-medium text-n-slate-12"
            >
              {{ attrs.ad_headline }}
            </span>
            <a
              v-if="attrs.ad_source_url"
              :href="attrs.ad_source_url"
              target="_blank"
              rel="noopener noreferrer"
              class="text-xs font-medium text-n-brand hover:underline"
            >
              {{ t('ARROYO.AD_SOURCE.OPEN_AD') }}
            </a>
          </div>
          <p
            v-if="adBody"
            class="text-sm whitespace-pre-line text-n-slate-11"
            :class="{ 'line-clamp-2': !expanded }"
          >
            {{ adBody }}
          </p>
          <button
            v-if="isLongBody"
            type="button"
            class="self-start text-xs font-medium text-n-brand hover:underline"
            @click="expanded = !expanded"
          >
            {{
              expanded
                ? t('ARROYO.AD_SOURCE.SHOW_LESS')
                : t('ARROYO.AD_SOURCE.SHOW_MORE')
            }}
          </button>
          <span v-if="adMeta" class="text-xs truncate text-n-slate-11">
            {{ adMeta }}
          </span>
        </div>
      </div>
    </div>
  </div>
</template>
