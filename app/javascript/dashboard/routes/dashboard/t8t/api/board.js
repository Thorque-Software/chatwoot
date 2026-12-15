/* global axios */
import ApiClient from 'dashboard/api/ApiClient';

// Embudo unificado del panel (Api::V1::Accounts::T8t::BoardController)
class BoardAPI extends ApiClient {
  constructor() {
    super('t8t/commercial/board', { accountScoped: true });
  }

  get(params) {
    return axios.get(this.url, { params });
  }

  getOpportunities(params) {
    return axios.get(`${this.url}/opportunities`, { params });
  }

  exportCsv(params) {
    return axios.get(`${this.url}/export`, { params });
  }
}

export default new BoardAPI();
