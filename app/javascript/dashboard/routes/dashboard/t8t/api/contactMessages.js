/* global axios */
import ApiClient from 'dashboard/api/ApiClient';

class T8tContactMessagesAPI extends ApiClient {
  constructor() {
    super('t8t/contact_messages', { accountScoped: true });
  }

  searchContacts(query = '') {
    return axios.get(`${this.url}/contacts`, { params: { q: query } });
  }

  send(data) {
    return axios.post(this.url, data);
  }
}

export default new T8tContactMessagesAPI();
