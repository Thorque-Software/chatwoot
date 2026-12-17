import { sendRegistrationToServer } from 'dashboard/helper/pushHelper';
import {
  buildNotificationContent,
  ensurePushSubscription,
  requestPermissionOnFirstInteraction,
  shouldNotifyNewMessage,
  showNewMessageNotification,
} from '../newMessageNotifications';

vi.mock('dashboard/helper/pushHelper', () => ({
  sendRegistrationToServer: vi.fn().mockResolvedValue(null),
}));

const config = { enabled: true, inbox_ids: [], show_preview: true };

const makeMessage = (overrides = {}) => ({
  account_id: 1,
  conversation_id: 42,
  message_type: 0,
  private: false,
  content: 'Hola, quería consultar por la bici',
  sender: { type: 'contact', name: 'Ana', phone_number: '+5491100000000' },
  ...overrides,
});

const makeStore = ({ conversation, selectedChat = {} } = {}) => ({
  getters: {
    getConversationById: () => conversation,
    getSelectedChat: selectedChat,
    getCurrentAccountId: 1,
  },
});

const translate = (key, params = {}) => {
  if (key === 'T8T.NEW_MESSAGE_NOTIFICATIONS.TITLE_WITH_NAME') {
    return `Nuevo mensaje de ${params.name}`;
  }
  return key;
};

class FakeNotification {
  constructor(title, options) {
    this.title = title;
    this.options = options;
    this.closed = false;
    FakeNotification.instances.push(this);
  }

  close() {
    this.closed = true;
  }
}
FakeNotification.instances = [];

describe('new message notifications', () => {
  beforeEach(() => {
    vi.spyOn(document, 'hasFocus').mockReturnValue(true);
    FakeNotification.instances = [];
    FakeNotification.permission = 'granted';
    FakeNotification.requestPermission = vi.fn();
  });

  afterEach(() => {
    vi.restoreAllMocks();
    vi.unstubAllGlobals();
  });

  describe('shouldNotifyNewMessage', () => {
    it('requires the module to be enabled', () => {
      expect(
        shouldNotifyNewMessage(makeMessage(), makeStore(), {
          ...config,
          enabled: false,
        })
      ).toBe(false);
    });

    it('ignores outgoing, private and non-contact messages', () => {
      const store = makeStore();

      expect(
        shouldNotifyNewMessage(makeMessage({ message_type: 1 }), store, config)
      ).toBe(false);
      expect(
        shouldNotifyNewMessage(makeMessage({ private: true }), store, config)
      ).toBe(false);
      expect(
        shouldNotifyNewMessage(
          makeMessage({ sender: { type: 'user', id: 7 } }),
          store,
          config
        )
      ).toBe(false);
    });

    it('ignores pending conversations', () => {
      const store = makeStore({ conversation: { status: 'pending' } });

      expect(shouldNotifyNewMessage(makeMessage(), store, config)).toBe(false);
    });

    it('notifies incoming messages from open conversations', () => {
      const store = makeStore({ conversation: { status: 'open' } });

      expect(shouldNotifyNewMessage(makeMessage(), store, config)).toBe(true);
    });

    it('filters by configured inboxes', () => {
      const message = makeMessage();
      const conversation = { status: 'open', inbox_id: 3 };
      const store = makeStore({ conversation });

      expect(
        shouldNotifyNewMessage(message, store, {
          ...config,
          inbox_ids: [1, 2],
        })
      ).toBe(false);
      expect(
        shouldNotifyNewMessage(message, store, {
          ...config,
          inbox_ids: [3],
        })
      ).toBe(true);
    });

    it('skips the message when the focused window is already on that conversation', () => {
      const store = makeStore({
        conversation: { status: 'open' },
        selectedChat: { id: 42 },
      });

      expect(shouldNotifyNewMessage(makeMessage(), store, config)).toBe(false);

      vi.spyOn(document, 'hasFocus').mockReturnValue(false);
      expect(shouldNotifyNewMessage(makeMessage(), store, config)).toBe(true);
    });

    it('notifies when the focused window is on another conversation', () => {
      const store = makeStore({
        conversation: { status: 'open' },
        selectedChat: { id: 7 },
      });

      expect(shouldNotifyNewMessage(makeMessage(), store, config)).toBe(true);
    });
  });

  describe('buildNotificationContent', () => {
    it('builds the title from the contact name and the message body', () => {
      expect(
        buildNotificationContent(makeMessage(), config, translate)
      ).toEqual({
        title: 'Nuevo mensaje de Ana',
        body: 'Hola, quería consultar por la bici',
      });
    });

    it('truncates long previews', () => {
      const content = 'a'.repeat(200);
      const { body } = buildNotificationContent(
        makeMessage({ content }),
        config,
        translate
      );

      expect(body).toHaveLength(140);
      expect(body.endsWith('…')).toBe(true);
    });

    it('hides the preview when show_preview is false', () => {
      expect(
        buildNotificationContent(
          makeMessage({ content: 'Contenido privado' }),
          { ...config, show_preview: false },
          translate
        ).body
      ).toBe('T8T.NEW_MESSAGE_NOTIFICATIONS.BODY_WITHOUT_PREVIEW');
    });

    it('uses an attachment fallback when there is no text', () => {
      expect(
        buildNotificationContent(
          makeMessage({ content: null, attachments: [{ id: 1 }] }),
          config,
          translate
        ).body
      ).toBe('T8T.NEW_MESSAGE_NOTIFICATIONS.ATTACHMENT');
    });

    it('uses the phone number when the contact has no name', () => {
      expect(
        buildNotificationContent(
          makeMessage({
            sender: { type: 'contact', name: '', phone_number: '+5412345' },
          }),
          config,
          translate
        ).title
      ).toBe('Nuevo mensaje de +5412345');
    });
  });

  describe('showNewMessageNotification', () => {
    it('shows a desktop notification and opens the conversation on click', () => {
      vi.stubGlobal('Notification', FakeNotification);
      vi.spyOn(window, 'focus').mockImplementation(() => {});
      const router = { push: vi.fn() };

      const notification = showNewMessageNotification(makeMessage(), {
        store: makeStore({ conversation: { status: 'open' } }),
        router,
        t: translate,
        config,
      });

      expect(FakeNotification.instances).toHaveLength(1);
      expect(notification.title).toBe('Nuevo mensaje de Ana');
      expect(notification.options.body).toBe(
        'Hola, quería consultar por la bici'
      );
      expect(notification.options.tag).toBe('t8t-message-1-42');

      notification.onclick();
      expect(window.focus).toHaveBeenCalled();
      expect(router.push).toHaveBeenCalledWith(
        '/app/accounts/1/conversations/42'
      );
      expect(notification.closed).toBe(true);
    });

    it('falls back to the service worker when Notification cannot be constructed', async () => {
      const showNotification = vi.fn().mockResolvedValue();
      Object.defineProperty(navigator, 'serviceWorker', {
        configurable: true,
        value: { ready: Promise.resolve({ showNotification }) },
      });
      function ThrowingNotification() {
        throw new TypeError('Illegal constructor');
      }
      ThrowingNotification.permission = 'granted';
      vi.stubGlobal('Notification', ThrowingNotification);

      const result = showNewMessageNotification(makeMessage(), {
        store: makeStore({ conversation: { status: 'open' } }),
        router: { push: vi.fn() },
        t: translate,
        config,
      });

      await expect(result).resolves.toBeUndefined();
      expect(showNotification).toHaveBeenCalledWith(
        'Nuevo mensaje de Ana',
        expect.objectContaining({
          body: 'Hola, quería consultar por la bici',
          tag: 't8t-message-1-42',
          requireInteraction: true,
          data: expect.objectContaining({
            url: expect.stringContaining('/app/accounts/1/conversations/42'),
            conversationId: 42,
          }),
        })
      );

      delete navigator.serviceWorker;
    });

    it('does nothing when the browser permission is not granted', () => {
      FakeNotification.permission = 'denied';
      vi.stubGlobal('Notification', FakeNotification);

      expect(
        showNewMessageNotification(makeMessage(), {
          store: makeStore({ conversation: { status: 'open' } }),
          router: { push: vi.fn() },
          t: translate,
          config,
        })
      ).toBeNull();
    });
  });

  describe('requestPermissionOnFirstInteraction', () => {
    it('asks for permission on the first click when the module is enabled', () => {
      const { requestPermission } = FakeNotification;
      FakeNotification.permission = 'default';
      vi.stubGlobal('Notification', FakeNotification);

      requestPermissionOnFirstInteraction();
      expect(requestPermission).not.toHaveBeenCalled();

      window.dispatchEvent(new Event('click'));
      expect(requestPermission).toHaveBeenCalledTimes(1);
    });

    it('calls the granted callback immediately when permission is already granted', () => {
      FakeNotification.permission = 'granted';
      vi.stubGlobal('Notification', FakeNotification);
      const onGranted = vi.fn();

      requestPermissionOnFirstInteraction(onGranted);

      expect(onGranted).toHaveBeenCalledTimes(1);
    });
  });

  describe('ensurePushSubscription', () => {
    afterEach(() => {
      delete navigator.serviceWorker;
      delete window.chatwootConfig;
      delete window.PushManager;
    });

    it('reuses or creates the push subscription and registers it on the server', async () => {
      FakeNotification.permission = 'granted';
      vi.stubGlobal('Notification', FakeNotification);
      window.chatwootConfig = { vapidPublicKey: new Uint8Array([1, 2, 3]) };
      window.PushManager = function PushManager() {};
      const subscription = {
        endpoint: 'https://push.example/sub',
        getKey: vi.fn(),
      };
      const pushManager = {
        getSubscription: vi.fn().mockResolvedValue(null),
        subscribe: vi.fn().mockResolvedValue(subscription),
      };
      const registration = { pushManager };
      const register = vi.fn().mockResolvedValue(registration);
      Object.defineProperty(navigator, 'serviceWorker', {
        configurable: true,
        value: { register, ready: Promise.resolve(registration) },
      });

      await expect(ensurePushSubscription()).resolves.toBe(subscription);
      expect(register).toHaveBeenCalledWith('/sw.js');
      expect(pushManager.subscribe).toHaveBeenCalledWith({
        userVisibleOnly: true,
        applicationServerKey: window.chatwootConfig.vapidPublicKey,
      });
      expect(sendRegistrationToServer).toHaveBeenCalledWith(subscription);
    });

    it('returns null when notification permission is not granted', async () => {
      FakeNotification.permission = 'denied';
      vi.stubGlobal('Notification', FakeNotification);

      await expect(ensurePushSubscription()).resolves.toBeNull();
    });
  });
});
