<script setup>
import { computed, reactive, ref } from 'vue';
import { useI18n } from 'vue-i18n';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Select from 'dashboard/components-next/select/Select.vue';
import TextArea from 'dashboard/components-next/textarea/TextArea.vue';
import {
  BUTTON_TYPES,
  LANGUAGES,
  MAX_BODY,
  MAX_BUTTONS,
  MAX_BUTTON_TEXT,
  MAX_FOOTER,
  MAX_HEADER,
  MAX_NAME,
  MAX_PHONE,
  MAX_URL,
  buildTemplatePayload,
  createEmptyButton,
  extractVariables,
  validateTemplate,
} from '../helper';

const props = defineProps({
  busy: { type: Boolean, default: false },
  serverErrors: { type: Array, default: () => [] },
});

const emit = defineEmits(['submit', 'cancel']);

const { t } = useI18n();
const clientErrors = ref([]);

const form = reactive({
  name: '',
  language: 'es_AR',
  parameter_format: 'named',
  header_text: '',
  body_text: '',
  footer_text: '',
  examples: {},
  buttons: [],
});

const languageOptions = LANGUAGES;
const parameterFormatOptions = computed(() => [
  {
    value: 'named',
    label: t('T8T.MARKETING_TEMPLATES.FORM.PARAMETER_FORMAT_NAMED'),
  },
  {
    value: 'positional',
    label: t('T8T.MARKETING_TEMPLATES.FORM.PARAMETER_FORMAT_POSITIONAL'),
  },
]);
const buttonTypeOptions = computed(() =>
  BUTTON_TYPES.map(type => ({
    value: type,
    label: t(`T8T.MARKETING_TEMPLATES.BUTTON_TYPES.${type}`),
  }))
);
const variables = computed(() => extractVariables(form.body_text));
const bodyHelp = computed(() =>
  form.parameter_format === 'named'
    ? t('T8T.MARKETING_TEMPLATES.FORM.BODY_HELP_NAMED')
    : t('T8T.MARKETING_TEMPLATES.FORM.BODY_HELP_POSITIONAL')
);
const errorMessage = error =>
  t(`T8T.MARKETING_TEMPLATES.ERRORS.${error.key}`, error.params || {});

const allErrors = computed(() => [
  ...clientErrors.value.map(error => errorMessage(error)),
  ...props.serverErrors,
]);

const addButton = () => {
  if (form.buttons.length < MAX_BUTTONS) form.buttons.push(createEmptyButton());
};

const removeButton = index => {
  form.buttons.splice(index, 1);
};

const urlHasVariable = button =>
  String(button.url || '').includes('{{') ||
  String(button.url || '').includes('}}');

const submit = () => {
  clientErrors.value = validateTemplate(form);
  if (clientErrors.value.length) return;
  emit('submit', buildTemplatePayload(form));
};
</script>

<template>
  <form
    class="rounded-lg border border-n-weak bg-n-background p-4"
    data-testid="meta-template-form"
    @submit.prevent="submit"
  >
    <div class="mb-4">
      <h2 class="text-heading-2 text-n-slate-12">
        {{ t('T8T.MARKETING_TEMPLATES.FORM.TITLE') }}
      </h2>
      <p class="mt-1 mb-0 text-body-main text-n-slate-11">
        {{ t('T8T.MARKETING_TEMPLATES.FORM.DESCRIPTION') }}
      </p>
    </div>

    <div
      v-if="allErrors.length"
      class="mb-4 rounded-lg border border-n-ruby-8/40 bg-n-ruby-9/10 p-3"
      role="alert"
      data-testid="template-form-errors"
    >
      <ul class="mb-0 list-disc space-y-1 ps-5 text-label-small text-n-ruby-11">
        <li v-for="error in allErrors" :key="error">
          {{ error }}
        </li>
      </ul>
    </div>

    <div class="grid gap-4 md:grid-cols-2">
      <div>
        <Input
          v-model="form.name"
          :label="t('T8T.MARKETING_TEMPLATES.FORM.NAME')"
          :placeholder="t('T8T.MARKETING_TEMPLATES.FORM.NAME_PLACEHOLDER')"
          :maxlength="MAX_NAME"
          :message="t('T8T.MARKETING_TEMPLATES.FORM.NAME_HELP')"
        />
      </div>
      <div class="flex flex-col gap-1">
        <span class="text-label-small font-medium text-n-slate-12">
          {{ t('T8T.MARKETING_TEMPLATES.FORM.LANGUAGE') }}
        </span>
        <Select v-model="form.language" :options="languageOptions" />
      </div>
    </div>

    <div class="mt-4 grid gap-4 md:grid-cols-2">
      <div class="rounded-lg border border-n-weak bg-n-alpha-black2 p-3">
        <p class="mb-1 text-label-small font-medium text-n-slate-12">
          {{ t('T8T.MARKETING_TEMPLATES.FORM.CATEGORY') }}
        </p>
        <p class="mb-0 text-label-small text-n-slate-11">
          {{ t('T8T.MARKETING_TEMPLATES.FORM.CATEGORY_HELP') }}
        </p>
      </div>
      <div class="flex flex-col gap-1">
        <span class="text-label-small font-medium text-n-slate-12">
          {{ t('T8T.MARKETING_TEMPLATES.FORM.PARAMETER_FORMAT') }}
        </span>
        <Select
          v-model="form.parameter_format"
          :options="parameterFormatOptions"
        />
      </div>
    </div>

    <div class="mt-4">
      <Input
        v-model="form.header_text"
        :label="t('T8T.MARKETING_TEMPLATES.FORM.HEADER')"
        :placeholder="t('T8T.MARKETING_TEMPLATES.FORM.HEADER_PLACEHOLDER')"
        :maxlength="MAX_HEADER"
        :message="t('T8T.MARKETING_TEMPLATES.FORM.HEADER_HELP')"
      />
    </div>

    <div class="mt-4">
      <TextArea
        v-model="form.body_text"
        :label="t('T8T.MARKETING_TEMPLATES.FORM.BODY')"
        :placeholder="t('T8T.MARKETING_TEMPLATES.FORM.BODY_PLACEHOLDER')"
        :max-length="MAX_BODY"
        show-character-count
        auto-height
        min-height="6rem"
        :message="bodyHelp"
      />
    </div>

    <div
      v-if="variables.length"
      class="mt-3 rounded-lg border border-n-weak bg-n-alpha-black2 p-3"
      data-testid="template-examples"
    >
      <h3 class="mb-2 text-label-small font-medium text-n-slate-12">
        {{ t('T8T.MARKETING_TEMPLATES.FORM.EXAMPLES_TITLE') }}
      </h3>
      <p class="mb-3 text-label-small text-n-slate-11">
        {{ t('T8T.MARKETING_TEMPLATES.FORM.EXAMPLES_HELP') }}
      </p>
      <div class="grid gap-3 md:grid-cols-2">
        <Input
          v-for="variable in variables"
          :key="variable"
          :model-value="form.examples[variable] || ''"
          :label="
            t('T8T.MARKETING_TEMPLATES.FORM.EXAMPLE_FOR', {
              variable: `{{${variable}}}`,
            })
          "
          :placeholder="t('T8T.MARKETING_TEMPLATES.FORM.EXAMPLE_PLACEHOLDER')"
          @update:model-value="form.examples[variable] = $event"
        />
      </div>
    </div>

    <div class="mt-4">
      <Input
        v-model="form.footer_text"
        :label="t('T8T.MARKETING_TEMPLATES.FORM.FOOTER')"
        :placeholder="t('T8T.MARKETING_TEMPLATES.FORM.FOOTER_PLACEHOLDER')"
        :maxlength="MAX_FOOTER"
        :message="t('T8T.MARKETING_TEMPLATES.FORM.FOOTER_HELP')"
      />
    </div>

    <section class="mt-5">
      <div class="flex flex-wrap items-center justify-between gap-2">
        <div>
          <h3 class="text-label-small font-medium text-n-slate-12">
            {{ t('T8T.MARKETING_TEMPLATES.FORM.BUTTONS_TITLE') }}
          </h3>
          <p class="mt-1 mb-0 text-label-small text-n-slate-11">
            {{ t('T8T.MARKETING_TEMPLATES.FORM.BUTTONS_HELP') }}
          </p>
        </div>
        <Button
          type="button"
          slate
          faded
          sm
          icon="i-lucide-plus"
          :label="t('T8T.MARKETING_TEMPLATES.FORM.ADD_BUTTON')"
          :disabled="form.buttons.length >= MAX_BUTTONS"
          @click="addButton"
        />
      </div>

      <div
        v-for="(button, index) in form.buttons"
        :key="index"
        class="mt-3 rounded-lg border border-n-weak bg-n-alpha-black2 p-3"
        data-testid="template-button-row"
      >
        <div class="flex items-start gap-2">
          <div class="grid flex-1 gap-3 md:grid-cols-2">
            <div class="flex flex-col gap-1">
              <span class="text-label-small font-medium text-n-slate-12">
                {{ t('T8T.MARKETING_TEMPLATES.FORM.BUTTON_TYPE') }}
              </span>
              <Select v-model="button.type" :options="buttonTypeOptions" />
            </div>
            <Input
              v-if="button.type !== 'COPY_CODE'"
              v-model="button.text"
              :label="t('T8T.MARKETING_TEMPLATES.FORM.BUTTON_TEXT')"
              :maxlength="MAX_BUTTON_TEXT"
            />
            <Input
              v-if="button.type === 'URL'"
              v-model="button.url"
              type="url"
              :label="t('T8T.MARKETING_TEMPLATES.FORM.BUTTON_URL')"
              :maxlength="MAX_URL"
              :placeholder="
                t('T8T.MARKETING_TEMPLATES.FORM.BUTTON_URL_PLACEHOLDER')
              "
            />
            <Input
              v-if="button.type === 'URL' && urlHasVariable(button)"
              v-model="button.example"
              :label="t('T8T.MARKETING_TEMPLATES.FORM.BUTTON_URL_EXAMPLE')"
            />
            <Input
              v-if="button.type === 'PHONE_NUMBER'"
              v-model="button.phone_number"
              type="tel"
              :label="t('T8T.MARKETING_TEMPLATES.FORM.BUTTON_PHONE')"
              :maxlength="MAX_PHONE"
              placeholder="15550051310"
            />
            <Input
              v-if="button.type === 'COPY_CODE'"
              v-model="button.example"
              :label="t('T8T.MARKETING_TEMPLATES.FORM.BUTTON_COPY_EXAMPLE')"
              maxlength="20"
            />
          </div>
          <button
            type="button"
            class="mt-6 inline-flex size-8 shrink-0 items-center justify-center rounded-md text-n-slate-11 hover:bg-n-alpha-2 focus-visible:outline focus-visible:outline-2 focus-visible:outline-n-blue-9"
            :aria-label="t('T8T.MARKETING_TEMPLATES.FORM.REMOVE_BUTTON')"
            @click="removeButton(index)"
          >
            <span class="i-lucide-trash-2 size-4" aria-hidden="true" />
          </button>
        </div>
      </div>
    </section>

    <div class="mt-5 flex flex-wrap justify-end gap-2">
      <Button
        type="button"
        slate
        faded
        :label="t('T8T.MARKETING_TEMPLATES.FORM.CANCEL')"
        :disabled="busy"
        @click="emit('cancel')"
      />
      <Button
        type="submit"
        :label="t('T8T.MARKETING_TEMPLATES.FORM.SUBMIT')"
        :is-loading="busy"
        :disabled="busy"
      />
    </div>
  </form>
</template>
