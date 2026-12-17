import { mount, flushPromises, enableAutoUnmount } from '@vue/test-utils';
import { useAlert } from 'dashboard/composables';
import ContactPickerModal from '../ContactPickerModal.vue';
import T8tContactMessagesAPI from '../../api/contactMessages';

vi.mock('vue-i18n', async importOriginal => ({
  ...(await importOriginal()),
  useI18n: () => ({ t: key => key }),
}));
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));

enableAutoUnmount(afterEach);

const contacts = [
  { id: 1, name: 'Ana Perez', phone_number: '+5491100000000', thumbnail: '' },
  { id: 2, name: 'Bruno Diaz', phone_number: '+5491100000001', thumbnail: '' },
];

const modalStubs = {
  'woot-modal': { template: '<div><slot /></div>' },
  'woot-modal-header': {
    props: ['headerTitle'],
    template: '<h2>{{ headerTitle }}</h2>',
  },
};

describe('T8t contact picker modal', () => {
  beforeEach(() => {
    vi.spyOn(T8tContactMessagesAPI, 'searchContacts').mockResolvedValue({
      data: { payload: contacts },
    });
    vi.spyOn(T8tContactMessagesAPI, 'send').mockResolvedValue({
      data: { message: { id: 99, conversation_id: 5 } },
    });
  });

  afterEach(() => vi.restoreAllMocks());

  it('lists saved contacts and sends the selected one as a contact card', async () => {
    const wrapper = mount(ContactPickerModal, {
      props: { show: false, conversationId: 5 },
      global: { stubs: modalStubs },
    });

    await wrapper.setProps({ show: true });
    await flushPromises();

    expect(wrapper.text()).toContain('Ana Perez');
    expect(wrapper.text()).toContain('+5491100000000');

    const contactButton = wrapper
      .findAll('button')
      .find(button => button.text().includes('Bruno Diaz'));
    await contactButton.trigger('click');

    const sendButton = wrapper
      .findAll('button')
      .find(button =>
        button.text().includes('T8T.CONTACT_MESSAGES.MODAL.SEND')
      );
    await sendButton.trigger('click');
    await flushPromises();

    expect(T8tContactMessagesAPI.send).toHaveBeenCalledWith({
      contact_id: 2,
      conversation_id: 5,
    });
    expect(wrapper.emitted('sent')).toEqual([[{ id: 99, conversation_id: 5 }]]);
    expect(wrapper.emitted('close')).toHaveLength(1);
    expect(useAlert).toHaveBeenCalledWith('T8T.CONTACT_MESSAGES.SENT');
  });
});
