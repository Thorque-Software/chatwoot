import { emitter } from 'shared/helpers/mitt';
import { MESSAGE_TYPE, CONVERSATION_STATUS } from 'shared/constants/messages';
import { frontendURL, conversationUrl } from 'dashboard/helper/URLHelper';

export const NEW_MESSAGE_EVENT = 'arroyo:new-message';

const MAX_PREVIEW_LENGTH = 140;
const DEFAULT_ICON = '/android-icon-192x192.png';

export const emitNewMessage = data => emitter.emit(NEW_MESSAGE_EVENT, data);

export const subscribeNewMessages = handler => {
  emitter.on(NEW_MESSAGE_EVENT, handler);
  return () => emitter.off(NEW_MESSAGE_EVENT, handler);
};

export const isWindowFocused = () =>
  typeof document !== 'undefined' && !document.hidden && document.hasFocus();

const truncate = (text, maxLength = MAX_PREVIEW_LENGTH) => {
  if (text.length <= maxLength) return text;
  return `${text.slice(0, maxLength - 1).trimEnd()}…`;
};

export const shouldNotifyNewMessage = (data, store, config = {}) => {
  if (!data || !config.enabled) return false;
  if (Number(data.message_type) !== MESSAGE_TYPE.INCOMING) return false;
  if (data.private) return false;
  if (data.sender && data.sender.type !== 'contact') return false;

  const conversationId = Number(data.conversation_id);
  if (!conversationId) return false;

  const conversation = store?.getters?.getConversationById?.(conversationId);
  if (conversation?.status === CONVERSATION_STATUS.PENDING) return false;

  const inboxIds = Array.isArray(config.inbox_ids)
    ? config.inbox_ids.map(Number)
    : [];
  if (
    inboxIds.length &&
    conversation?.inbox_id != null &&
    !inboxIds.includes(Number(conversation.inbox_id))
  ) {
    return false;
  }

  const selectedChat = store?.getters?.getSelectedChat;
  if (isWindowFocused() && Number(selectedChat?.id) === conversationId) {
    return false;
  }

  return true;
};

export const buildNotificationContent = (data, config = {}, t = key => key) => {
  const sender = data.sender || {};
  const name = `${sender.name || sender.phone_number || ''}`.trim();
  const title = name
    ? t('ARROYO.NEW_MESSAGE_NOTIFICATIONS.TITLE_WITH_NAME', { name })
    : t('ARROYO.NEW_MESSAGE_NOTIFICATIONS.TITLE');

  const content = `${data.content || ''}`.trim();
  let body;

  if (config.show_preview === false) {
    body = t('ARROYO.NEW_MESSAGE_NOTIFICATIONS.BODY_WITHOUT_PREVIEW');
  } else if (content) {
    body = truncate(content);
  } else if (Array.isArray(data.attachments) && data.attachments.length) {
    body = t('ARROYO.NEW_MESSAGE_NOTIFICATIONS.ATTACHMENT');
  } else {
    body = t('ARROYO.NEW_MESSAGE_NOTIFICATIONS.EMPTY_BODY');
  }

  return { title, body };
};

export const showNewMessageNotification = (
  data,
  { store, router, t, config } = {}
) => {
  if (!shouldNotifyNewMessage(data, store, config)) return null;
  if (typeof Notification === 'undefined') return null;
  if (Notification.permission !== 'granted') return null;

  const { title, body } = buildNotificationContent(data, config, t);
  const conversationId = Number(data.conversation_id);
  const accountId = data.account_id || store?.getters?.getCurrentAccountId;
  const path = frontendURL(conversationUrl({ accountId, id: conversationId }));

  try {
    const notification = new Notification(title, {
      body,
      tag: `arroyo-message-${accountId}-${conversationId}`,
      icon: data.sender?.thumbnail || DEFAULT_ICON,
      data: { url: path, conversationId },
    });

    notification.onclick = () => {
      window.focus();
      router?.push?.(path);
      notification.close?.();
    };

    return notification;
  } catch (_) {
    return null;
  }
};

let permissionListenerAttached = false;

export const requestPermissionOnFirstInteraction = () => {
  if (typeof Notification === 'undefined') return;
  if (Notification.permission !== 'default') return;
  if (permissionListenerAttached) return;

  permissionListenerAttached = true;
  const askPermission = () => {
    window.removeEventListener('click', askPermission, true);
    window.removeEventListener('keydown', askPermission, true);
    permissionListenerAttached = false;
    try {
      Notification.requestPermission();
    } catch (_) {
      // ignore browsers that require a callback
    }
  };

  window.addEventListener('click', askPermission, true);
  window.addEventListener('keydown', askPermission, true);
};
