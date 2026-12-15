/* global axios */
import ApiClient from 'dashboard/api/ApiClient';

class T8tMarketingTemplatesAPI extends ApiClient {
  constructor() {
    super('t8t/marketing_templates', { accountScoped: true });
  }

  createTemplate(data) {
    return axios.post(this.url, data);
  }

  syncTemplates(inboxId) {
    return axios.post(`${this.url}/sync`, { inbox_id: inboxId });
  }
}

export default new T8tMarketingTemplatesAPI();
