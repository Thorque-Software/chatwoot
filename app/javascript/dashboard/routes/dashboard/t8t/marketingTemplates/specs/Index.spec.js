import { mount, flushPromises, enableAutoUnmount } from '@vue/test-utils';
import Index from '../Index.vue';
import TemplateForm from '../components/TemplateForm.vue';
import T8tMarketingTemplatesAPI from '../../api/marketingTemplates';

vi.mock('vue-i18n', async importOriginal => ({
  ...(await importOriginal()),
  useI18n: () => ({ t: key => key }),
}));
vi.mock('dashboard/composables', () => ({ useAlert: vi.fn() }));

enableAutoUnmount(afterEach);

const inbox = {
  id: 3,
  name: 'Ventas',
  phone_number: '+5491100000000',
  templates: [
    {
      id: '1',
      name: 'promo_verano',
      language: 'es_AR',
      category: 'MARKETING',
      status: 'APPROVED',
      parameter_format: 'NAMED',
      components: [{ type: 'BODY', text: 'Hola {{nombre}}, mirá la promo.' }],
    },
  ],
};

describe('T8t marketing templates page', () => {
  beforeEach(() => {
    vi.spyOn(T8tMarketingTemplatesAPI, 'get').mockResolvedValue({
      data: { inboxes: [inbox], can_manage: true },
    });
    vi.spyOn(T8tMarketingTemplatesAPI, 'syncTemplates').mockResolvedValue({
      data: { inbox },
    });
    vi.spyOn(T8tMarketingTemplatesAPI, 'createTemplate').mockResolvedValue({
      data: { template: {}, inbox },
    });
  });

  afterEach(() => vi.restoreAllMocks());

  it('lists Marketing templates with Meta instructions and opens the form', async () => {
    const wrapper = mount(Index);
    await flushPromises();

    expect(wrapper.text()).toContain('promo_verano');
    expect(wrapper.text()).toContain('T8T.MARKETING_TEMPLATES.APPROVED_HINT');
    expect(wrapper.find('[data-testid="meta-template-guide"]').exists()).toBe(
      true
    );

    const newButton = wrapper
      .findAll('button')
      .find(button => button.text().includes('T8T.MARKETING_TEMPLATES.NEW'));
    await newButton.trigger('click');

    expect(wrapper.find('[data-testid="meta-template-form"]').exists()).toBe(
      true
    );
  });

  it('refreshes templates from Meta', async () => {
    const wrapper = mount(Index);
    await flushPromises();

    const refreshButton = wrapper
      .findAll('button')
      .find(button =>
        button.text().includes('T8T.MARKETING_TEMPLATES.REFRESH')
      );
    await refreshButton.trigger('click');
    await flushPromises();

    expect(T8tMarketingTemplatesAPI.syncTemplates).toHaveBeenCalledWith(3);
  });

  it('renders the template form with variable examples', async () => {
    const wrapper = mount(TemplateForm);
    const body = wrapper.find('textarea');
    await body.setValue('Hola {{nombre}}, mirá la promo.');
    await flushPromises();

    expect(wrapper.find('[data-testid="template-examples"]').exists()).toBe(
      true
    );
    expect(wrapper.text()).toContain(
      'T8T.MARKETING_TEMPLATES.FORM.EXAMPLES_TITLE'
    );
  });
});
