/* global axios */
import ApiClient from 'dashboard/api/ApiClient';

class T8tStartedConversationsAPI extends ApiClient {
  constructor() {
    super('t8t/started_conversations', { accountScoped: true });
  }

  getReport(params) {
    return axios.get(this.url, { params });
  }
}

export default new T8tStartedConversationsAPI();
