<script setup>
import { computed, onMounted, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import Button from 'dashboard/components-next/button/Button.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import T8tMarketingTemplatesAPI from '../api/marketingTemplates';
import MetaGuide from './components/MetaGuide.vue';
import TemplateCard from './components/TemplateCard.vue';
import TemplateForm from './components/TemplateForm.vue';

const { t } = useI18n();

const inboxes = ref([]);
const canManage = ref(false);
const selectedInboxId = ref(null);
const isLoading = ref(false);
const isSaving = ref(false);
const isSyncing = ref(false);
const showForm = ref(false);
const serverErrors = ref([]);

const selectedInbox = computed(
  () => inboxes.value.find(inbox => inbox.id === selectedInboxId.value) || null
);
const inboxOptions = computed(() =>
  inboxes.value.map(inbox => ({
    value: inbox.id,
    label: inbox.phone_number
      ? `${inbox.name} — ${inbox.phone_number}`
      : inbox.name,
  }))
);
const templates = computed(() => selectedInbox.value?.templates || []);

const errorMessages = error => {
  const errors = error?.response?.data?.errors;
  if (Array.isArray(errors) && errors.length) return errors;
  return [t('T8T.MARKETING_TEMPLATES.ERRORS.GENERIC')];
};

const replaceInbox = updated => {
  if (!updated) return;
  inboxes.value = inboxes.value.map(inbox =>
    inbox.id === updated.id ? updated : inbox
  );
};

const load = async () => {
  isLoading.value = true;
  try {
    const { data } = await T8tMarketingTemplatesAPI.get();
    inboxes.value = data.inboxes || [];
    canManage.value = Boolean(data.can_manage);
    if (!inboxes.value.some(inbox => inbox.id === selectedInboxId.value)) {
      selectedInboxId.value = inboxes.value[0]?.id ?? null;
    }
  } catch (error) {
    useAlert(errorMessages(error)[0]);
  } finally {
    isLoading.value = false;
  }
};

const openForm = () => {
  serverErrors.value = [];
  showForm.value = true;
};

const closeForm = () => {
  showForm.value = false;
  serverErrors.value = [];
};

const createTemplate = async payload => {
  if (!selectedInboxId.value) return;
  isSaving.value = true;
  serverErrors.value = [];
  try {
    const { data } = await T8tMarketingTemplatesAPI.createTemplate({
      inbox_id: selectedInboxId.value,
      ...payload,
    });
    replaceInbox(data.inbox);
    closeForm();
    useAlert(t('T8T.MARKETING_TEMPLATES.CREATED'));
  } catch (error) {
    serverErrors.value = errorMessages(error);
  } finally {
    isSaving.value = false;
  }
};

const syncTemplates = async () => {
  if (!selectedInboxId.value) return;
  isSyncing.value = true;
  try {
    const { data } = await T8tMarketingTemplatesAPI.syncTemplates(
      selectedInboxId.value
    );
    replaceInbox(data.inbox);
    useAlert(t('T8T.MARKETING_TEMPLATES.SYNCED'));
  } catch (error) {
    useAlert(errorMessages(error)[0]);
  } finally {
    isSyncing.value = false;
  }
};

watch(selectedInboxId, () => {
  if (showForm.value) closeForm();
});

onMounted(load);
</script>

<template>
  <div
    class="relative w-full min-w-0 px-4 overflow-auto md:px-6 bg-n-surface-1"
  >
    <div class="flex flex-col min-w-0 gap-5 pt-6 pb-12 mx-auto max-w-6xl">
      <header class="flex flex-col gap-2">
        <h1 class="text-heading-1 text-n-slate-12">
          {{ t('T8T.MARKETING_TEMPLATES.TITLE') }}
        </h1>
        <p class="mb-0 text-body-main text-n-slate-11">
          {{ t('T8T.MARKETING_TEMPLATES.DESCRIPTION') }}
        </p>
      </header>

      <div v-if="isLoading" class="flex justify-center py-10">
        <Spinner />
      </div>

      <div
        v-else-if="!inboxes.length"
        class="grid gap-5 lg:grid-cols-[minmax(0,1fr)_22rem]"
      >
        <div
          class="rounded-lg border border-n-weak bg-n-background p-4 text-body-main text-n-slate-11"
          data-testid="no-whatsapp-cloud-inboxes"
        >
          {{ t('T8T.MARKETING_TEMPLATES.NO_INBOXES') }}
        </div>
        <MetaGuide />
      </div>

      <template v-else>
        <section
          class="flex flex-wrap items-end gap-3 p-4 border rounded-lg border-n-weak bg-n-background"
        >
          <label class="flex flex-col gap-1 min-w-56">
            <span class="text-label-small font-medium text-n-slate-12">
              {{ t('T8T.MARKETING_TEMPLATES.INBOX') }}
            </span>
            <Select
              v-model="selectedInboxId"
              :options="inboxOptions"
              data-testid="template-inbox"
            />
          </label>
          <p
            v-if="!canManage"
            class="pb-1 mb-0 text-label-small text-n-slate-11"
          >
            {{ t('T8T.MARKETING_TEMPLATES.ADMIN_ONLY') }}
          </p>
          <div class="flex flex-wrap gap-2 ms-auto">
            <Button
              v-if="canManage"
              slate
              faded
              icon="i-lucide-refresh-ccw"
              :label="t('T8T.MARKETING_TEMPLATES.REFRESH')"
              :is-loading="isSyncing"
              :disabled="isSyncing || isSaving"
              @click="syncTemplates"
            />
            <Button
              v-if="canManage"
              icon="i-lucide-plus"
              :label="t('T8T.MARKETING_TEMPLATES.NEW')"
              :disabled="isSyncing || showForm"
              @click="openForm"
            />
          </div>
        </section>

        <div class="grid min-w-0 gap-5 lg:grid-cols-[minmax(0,1fr)_22rem]">
          <main class="flex flex-col min-w-0 gap-4">
            <TemplateForm
              v-if="showForm && canManage"
              :busy="isSaving"
              :server-errors="serverErrors"
              @submit="createTemplate"
              @cancel="closeForm"
            />

            <template v-else>
              <div
                v-if="!templates.length"
                class="p-4 text-body-main border rounded-lg border-n-weak bg-n-background text-n-slate-11"
                data-testid="empty-templates"
              >
                {{ t('T8T.MARKETING_TEMPLATES.EMPTY') }}
              </div>
              <TemplateCard
                v-for="template in templates"
                :key="`${template.name}-${template.language}-${template.id}`"
                :template="template"
              />
            </template>
          </main>
          <MetaGuide />
        </div>
      </template>
    </div>
  </div>
</template>
