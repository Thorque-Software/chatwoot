import { mount } from '@vue/test-utils';
import AdSourceBanner from '../AdSourceBanner.vue';

const attrs = {
  ad_source: 'whatsapp_ad',
  ad_id: '120252797500050660',
  ad_headline: 'Contáctanos',
  ad_body: 'Conocé las lámparas de fotocurado disponibles en Dis-Den.',
  ad_source_url: 'https://www.instagram.com/p/DghwmfWAvPA/',
  ad_campaign_name: 'Campaña lámparas',
  ad_adset_name: 'Conjunto lámparas',
  ad_name: 'Anuncio lámparas',
};

describe('AdSourceBanner', () => {
  it('does not render without an ad source', () => {
    const wrapper = mount(AdSourceBanner, {
      props: { conversationAttributes: {} },
    });
    expect(wrapper.text()).not.toContain('Meta ad');
  });

  it('shows the ad offer, link and resolved names', () => {
    const wrapper = mount(AdSourceBanner, {
      props: { conversationAttributes: attrs },
    });
    expect(wrapper.text()).toContain('Meta ad');
    expect(wrapper.text()).toContain('Contáctanos');
    expect(wrapper.text()).toContain(attrs.ad_body);
    expect(wrapper.get('a').attributes('href')).toBe(attrs.ad_source_url);
    expect(wrapper.text()).toContain(
      'Campaña lámparas · Conjunto lámparas · Anuncio lámparas'
    );
  });

  it('toggles long ad text', async () => {
    const wrapper = mount(AdSourceBanner, {
      props: {
        conversationAttributes: {
          ...attrs,
          ad_body: 'a'.repeat(240),
        },
      },
    });
    expect(wrapper.text()).toContain('Show more');
    await wrapper.get('button').trigger('click');
    expect(wrapper.text()).toContain('Show less');
  });
});
