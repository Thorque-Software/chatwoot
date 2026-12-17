import { emitter } from 'shared/helpers/mitt';
import { MESSAGE_TYPE, CONVERSATION_STATUS } from 'shared/constants/messages';
import { frontendURL, conversationUrl } from 'dashboard/helper/URLHelper';
import { sendRegistrationToServer } from 'dashboard/helper/pushHelper';

export const NEW_MESSAGE_EVENT = 't8t:new-message';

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
    ? t('T8T.NEW_MESSAGE_NOTIFICATIONS.TITLE_WITH_NAME', { name })
    : t('T8T.NEW_MESSAGE_NOTIFICATIONS.TITLE');

  const content = `${data.content || ''}`.trim();
  let body;

  if (config.show_preview === false) {
    body = t('T8T.NEW_MESSAGE_NOTIFICATIONS.BODY_WITHOUT_PREVIEW');
  } else if (content) {
    body = truncate(content);
  } else if (Array.isArray(data.attachments) && data.attachments.length) {
    body = t('T8T.NEW_MESSAGE_NOTIFICATIONS.ATTACHMENT');
  } else {
    body = t('T8T.NEW_MESSAGE_NOTIFICATIONS.EMPTY_BODY');
  }

  return { title, body };
};

export const registerNotificationServiceWorker = () => {
  if (
    typeof navigator === 'undefined' ||
    !('serviceWorker' in navigator) ||
    typeof navigator.serviceWorker.register !== 'function'
  ) {
    return Promise.resolve(null);
  }
  return navigator.serviceWorker.register('/sw.js').catch(() => null);
};

// Suscribe este navegador al Web Push gratuito (VAPID propio, sin servicios pagos).
// Devuelve la suscripción si quedó registrada, o null si el navegador no lo soporta.
export const ensurePushSubscription = async () => {
  if (
    typeof window === 'undefined' ||
    typeof navigator === 'undefined' ||
    typeof Notification === 'undefined' ||
    Notification.permission !== 'granted'
  ) {
    return null;
  }
  if (!('serviceWorker' in navigator) || !('PushManager' in window)) {
    return null;
  }
  const applicationServerKey = window.chatwootConfig?.vapidPublicKey;
  if (!applicationServerKey) return null;

  try {
    await registerNotificationServiceWorker();
    const registration = await navigator.serviceWorker.ready;
    let subscription = await registration.pushManager.getSubscription();
    if (!subscription) {
      subscription = await registration.pushManager.subscribe({
        userVisibleOnly: true,
        applicationServerKey,
      });
    }
    await sendRegistrationToServer(subscription);
    return subscription;
  } catch (_) {
    return null;
  }
};

const showServiceWorkerNotification = (title, options, path) => {
  if (
    typeof navigator === 'undefined' ||
    !('serviceWorker' in navigator) ||
    typeof navigator.serviceWorker.ready?.then !== 'function'
  ) {
    return null;
  }
  const url = `${window.location.origin}${path}`;
  return navigator.serviceWorker.ready
    .then(registration =>
      registration.showNotification(title, {
        ...options,
        data: { ...options.data, url },
      })
    )
    .catch(() => null);
};

export const showNewMessageNotification = (
  data,
  { store, router, t, config, skipIfPushActive = false } = {}
) => {
  if (!shouldNotifyNewMessage(data, store, config)) return null;
  if (skipIfPushActive) return null;
  if (typeof Notification === 'undefined') return null;
  if (Notification.permission !== 'granted') return null;

  const { title, body } = buildNotificationContent(data, config, t);
  const conversationId = Number(data.conversation_id);
  const accountId = data.account_id || store?.getters?.getCurrentAccountId;
  const path = frontendURL(conversationUrl({ accountId, id: conversationId }));
  const options = {
    body,
    tag: `t8t-message-${accountId}-${conversationId}`,
    icon: data.sender?.thumbnail || DEFAULT_ICON,
    requireInteraction: true,
    data: { url: path, conversationId },
  };

  try {
    const notification = new Notification(title, options);

    notification.onclick = () => {
      window.focus();
      router?.push?.(path);
      notification.close?.();
    };

    return notification;
  } catch (_) {
    // Chrome Android no permite construir Notification: usa el service worker.
    return showServiceWorkerNotification(title, options, path);
  }
};

let permissionListenerAttached = false;

export const requestPermissionOnFirstInteraction = (onGranted = () => {}) => {
  if (typeof Notification === 'undefined') return;
  if (Notification.permission === 'denied') return;
  if (Notification.permission === 'granted') {
    onGranted();
    return;
  }
  if (Notification.permission !== 'default') return;
  if (permissionListenerAttached) return;

  permissionListenerAttached = true;
  const askPermission = () => {
    window.removeEventListener('click', askPermission, true);
    window.removeEventListener('keydown', askPermission, true);
    permissionListenerAttached = false;
    let handled = false;
    const handlePermission = permission => {
      if (handled) return;
      handled = true;
      if (permission === 'granted') onGranted();
    };
    try {
      const result = Notification.requestPermission(handlePermission);
      if (result && typeof result.then === 'function') {
        result.then(handlePermission).catch(() => {});
      }
    } catch (_) {
      // ignore browsers that require a callback
    }
  };

  window.addEventListener('click', askPermission, true);
  window.addEventListener('keydown', askPermission, true);
};
