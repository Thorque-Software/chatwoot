import { frontendURL } from 'dashboard/helper/URLHelper';
import Index from './Index.vue';

export default {
  routes: [
    { path: 'panel', name: 't8t_agent_panel', tab: 'activity' },
    { path: 'seguimientos', name: 't8t_follow_ups', tab: 'follow_ups' },
    { path: 'ventanas', name: 't8t_windows', tab: 'windows' },
    { path: 'postventa', name: 't8t_post_sale', tab: 'post_sale' },
  ].map(({ path, name, tab }) => ({
    path: frontendURL(`accounts/:accountId/t8t/${path}`),
    name,
    component: Index,
    meta: {
      permissions: ['administrator', 'agent'],
      t8tTab: tab,
    },
  })),
};
