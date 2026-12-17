const FAVICON_BADGE_SIZE_CLASS = 'favicon';

export const normalizeUnreadCount = value => {
  const count = Number(value);
  if (!Number.isFinite(count) || count <= 0) return 0;
  return Math.floor(count);
};

export const buildUnreadTitle = (baseTitle, count) => {
  const title = `${baseTitle || ''}`.trim();
  const unread = normalizeUnreadCount(count);
  if (!unread) return title;
  return `(${unread}) ${title}`.trim();
};

export const setDocumentTitle = (baseTitle, count) => {
  if (typeof document === 'undefined') return;
  document.title = buildUnreadTitle(baseTitle, count);
};

export const setFaviconBadge = hasUnread => {
  if (typeof document === 'undefined') return;
  document
    .querySelectorAll(`link.${FAVICON_BADGE_SIZE_CLASS}`)
    .forEach(favicon => {
      const baseHref =
        favicon.dataset.t8tBaseHref || favicon.getAttribute('href') || '';
      if (!baseHref || baseHref.includes('/favicon-badge-')) return;
      favicon.dataset.t8tBaseHref = baseHref;
      const badgeHref = baseHref.replace('/favicon-', '/favicon-badge-');
      favicon.setAttribute('href', hasUnread ? badgeHref : baseHref);
    });
};

export const setAppBadge = count => {
  if (typeof navigator === 'undefined') return;
  const unread = normalizeUnreadCount(count);
  try {
    if (unread > 0 && typeof navigator.setAppBadge === 'function') {
      Promise.resolve(navigator.setAppBadge(unread)).catch(() => {});
      return;
    }
    if (typeof navigator.clearAppBadge === 'function') {
      Promise.resolve(navigator.clearAppBadge()).catch(() => {});
    }
  } catch (_) {
    // Badging API no está disponible en este navegador
  }
};

export const applyUnreadIndicators = ({ baseTitle, count } = {}) => {
  const unread = normalizeUnreadCount(count);
  setDocumentTitle(baseTitle, unread);
  setFaviconBadge(unread > 0);
  setAppBadge(unread);
  return unread;
};
