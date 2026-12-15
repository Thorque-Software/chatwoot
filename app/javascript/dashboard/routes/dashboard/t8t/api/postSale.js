/* global axios */
import ApiClient from 'dashboard/api/ApiClient';

class T8tPostSaleAPI extends ApiClient {
  constructor() {
    super('t8t/post_sale', { accountScoped: true });
  }

  getFollowUps(params) {
    return axios.get(`${this.url}/follow_ups`, { params });
  }

  resolve(id, data) {
    return axios.post(`${this.url}/follow_ups/${id}/resolve`, data);
  }

  updatePurchase(reference, data) {
    return axios.patch(
      `${this.url}/purchases/${encodeURIComponent(reference)}`,
      data
    );
  }
}

export default new T8tPostSaleAPI();
