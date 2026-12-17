import {
  applyUnreadIndicators,
  buildUnreadTitle,
  normalizeUnreadCount,
  setAppBadge,
  setFaviconBadge,
} from '../unreadIndicators';

describe('unread indicators', () => {
  beforeEach(() => {
    document.title = 'Thorque CRM';
    document.head.innerHTML = `
      <link class="favicon" rel="icon" sizes="32x32" href="/favicon-32x32.png?v=thorque">
      <link class="favicon" rel="icon" sizes="96x96" href="/favicon-96x96.png?v=thorque">
    `;
  });

  afterEach(() => {
    vi.restoreAllMocks();
    vi.unstubAllGlobals();
    Object.defineProperty(navigator, 'setAppBadge', {
      configurable: true,
      value: undefined,
    });
    Object.defineProperty(navigator, 'clearAppBadge', {
      configurable: true,
      value: undefined,
    });
  });

  it('normalizes unread counts', () => {
    expect(normalizeUnreadCount(3)).toBe(3);
    expect(normalizeUnreadCount('2')).toBe(2);
    expect(normalizeUnreadCount(-1)).toBe(0);
    expect(normalizeUnreadCount('abc')).toBe(0);
  });

  it('prefixes the title with the unread count', () => {
    expect(buildUnreadTitle('Thorque CRM', 4)).toBe('(4) Thorque CRM');
    expect(buildUnreadTitle('Thorque CRM', 0)).toBe('Thorque CRM');
  });

  it('applies title, favicon and app badge indicators', () => {
    const setAppBadgeMock = vi.fn().mockResolvedValue();
    const clearAppBadgeMock = vi.fn().mockResolvedValue();
    Object.defineProperty(navigator, 'setAppBadge', {
      configurable: true,
      value: setAppBadgeMock,
    });
    Object.defineProperty(navigator, 'clearAppBadge', {
      configurable: true,
      value: clearAppBadgeMock,
    });

    applyUnreadIndicators({ baseTitle: 'Thorque CRM', count: 2 });

    expect(document.title).toBe('(2) Thorque CRM');
    const favicons = document.querySelectorAll('link.favicon');
    expect(favicons[0].getAttribute('href')).toBe(
      '/favicon-badge-32x32.png?v=thorque'
    );
    expect(favicons[1].getAttribute('href')).toBe(
      '/favicon-badge-96x96.png?v=thorque'
    );
    expect(setAppBadgeMock).toHaveBeenCalledWith(2);

    applyUnreadIndicators({ baseTitle: 'Thorque CRM', count: 0 });

    expect(document.title).toBe('Thorque CRM');
    expect(favicons[0].getAttribute('href')).toBe(
      '/favicon-32x32.png?v=thorque'
    );
    expect(clearAppBadgeMock).toHaveBeenCalled();
  });

  it('restores the original favicon when there are no unread chats', () => {
    setFaviconBadge(true);
    setFaviconBadge(true);
    setFaviconBadge(false);

    const favicon = document.querySelector('link.favicon');
    expect(favicon.getAttribute('href')).toBe('/favicon-32x32.png?v=thorque');
  });

  it('ignores browsers without the badging API', () => {
    expect(() => setAppBadge(3)).not.toThrow();
  });
});
