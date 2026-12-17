<script setup>
import { onBeforeUnmount, ref, watch } from 'vue';
import { useI18n } from 'vue-i18n';
import { useAlert } from 'dashboard/composables';
import Avatar from 'dashboard/components-next/avatar/Avatar.vue';
import Button from 'dashboard/components-next/button/Button.vue';
import Input from 'dashboard/components-next/input/Input.vue';
import Spinner from 'dashboard/components-next/spinner/Spinner.vue';
import T8tContactMessagesAPI from '../api/contactMessages';

const props = defineProps({
  show: { type: Boolean, default: false },
  conversationId: { type: [Number, String], required: true },
});

const emit = defineEmits(['close', 'sent']);

const { t } = useI18n();

const contacts = ref([]);
const query = ref('');
const isLoading = ref(false);
const isSending = ref(false);
const selectedContact = ref(null);
let searchTimer = null;

const errorMessage = error =>
  error?.response?.data?.errors?.[0] ||
  error?.response?.data?.error ||
  t('T8T.CONTACT_MESSAGES.ERRORS.GENERIC');

const loadContacts = async value => {
  isLoading.value = true;
  try {
    const { data } = await T8tContactMessagesAPI.searchContacts(value);
    contacts.value = data.payload || [];
  } catch (error) {
    contacts.value = [];
    useAlert(errorMessage(error));
  } finally {
    isLoading.value = false;
  }
};

const reset = () => {
  clearTimeout(searchTimer);
  query.value = '';
  contacts.value = [];
  selectedContact.value = null;
  isSending.value = false;
};

const close = () => {
  if (isSending.value) return;
  emit('close');
};

const selectContact = contact => {
  selectedContact.value = contact;
};

const backToList = () => {
  selectedContact.value = null;
};

const send = async () => {
  if (!selectedContact.value || isSending.value) return;
  isSending.value = true;
  try {
    const { data } = await T8tContactMessagesAPI.send({
      contact_id: selectedContact.value.id,
      conversation_id: props.conversationId,
    });
    useAlert(t('T8T.CONTACT_MESSAGES.SENT'));
    emit('sent', data.message);
    emit('close');
  } catch (error) {
    useAlert(errorMessage(error));
  } finally {
    isSending.value = false;
  }
};

watch(
  () => props.show,
  visible => {
    if (visible) {
      reset();
      loadContacts('');
    } else {
      reset();
    }
  },
  { immediate: true }
);

watch(query, value => {
  if (!props.show) return;
  clearTimeout(searchTimer);
  searchTimer = setTimeout(() => loadContacts(value), 300);
});

onBeforeUnmount(() => clearTimeout(searchTimer));
</script>

<template>
  <woot-modal :show="show" :on-close="close">
    <woot-modal-header
      :header-title="t('T8T.CONTACT_MESSAGES.MODAL.TITLE')"
      :header-content="
        selectedContact
          ? t('T8T.CONTACT_MESSAGES.MODAL.PREVIEW_SUBTITLE')
          : t('T8T.CONTACT_MESSAGES.MODAL.SUBTITLE')
      "
    />
    <div
      class="w-[30rem] max-w-[90vw] p-8 pt-4"
      data-testid="contact-message-picker"
    >
      <template v-if="!selectedContact">
        <Input
          v-model="query"
          :placeholder="t('T8T.CONTACT_MESSAGES.MODAL.SEARCH_PLACEHOLDER')"
          data-testid="contact-message-search"
        />
        <div v-if="isLoading" class="flex justify-center py-8">
          <Spinner />
        </div>
        <p
          v-else-if="!contacts.length"
          class="py-8 mb-0 text-center text-sm text-n-slate-11"
        >
          {{ t('T8T.CONTACT_MESSAGES.MODAL.EMPTY') }}
        </p>
        <ul
          v-else
          class="p-0 mt-3 mb-0 overflow-y-auto list-none divide-y divide-n-weak max-h-80"
        >
          <li v-for="contact in contacts" :key="contact.id">
            <button
              type="button"
              class="flex items-center w-full gap-3 px-2 py-2 text-left rounded-lg hover:bg-n-alpha-2"
              @click="selectContact(contact)"
            >
              <Avatar
                :src="contact.thumbnail"
                :name="contact.name || contact.phone_number"
                :size="36"
                rounded-full
              />
              <span class="flex-1 min-w-0">
                <span
                  class="block text-sm font-medium truncate text-n-slate-12"
                >
                  {{ contact.name || contact.phone_number }}
                </span>
                <span class="block text-xs truncate text-n-slate-11">
                  {{ contact.phone_number }}
                </span>
              </span>
            </button>
          </li>
        </ul>
      </template>

      <template v-else>
        <div class="p-4 border rounded-xl border-n-weak bg-n-solid-2">
          <div class="flex items-center gap-3">
            <Avatar
              :src="selectedContact.thumbnail"
              :name="selectedContact.name || selectedContact.phone_number"
              :size="44"
              rounded-full
            />
            <div class="flex-1 min-w-0">
              <p class="mb-0 text-sm font-medium truncate text-n-slate-12">
                {{ selectedContact.name || selectedContact.phone_number }}
              </p>
              <p class="mb-0 text-sm truncate text-n-slate-11">
                {{ selectedContact.phone_number }}
              </p>
            </div>
          </div>
        </div>
        <p class="mt-3 mb-0 text-xs text-n-slate-11">
          {{ t('T8T.CONTACT_MESSAGES.MODAL.CARD_HINT') }}
        </p>
        <div class="flex justify-end gap-2 mt-6">
          <Button
            variant="faded"
            color="slate"
            :label="t('T8T.CONTACT_MESSAGES.MODAL.BACK')"
            :disabled="isSending"
            @click="backToList"
          />
          <Button
            :label="t('T8T.CONTACT_MESSAGES.MODAL.SEND')"
            :is-loading="isSending"
            :disabled="isSending"
            @click="send"
          />
        </div>
      </template>
    </div>
  </woot-modal>
</template>
