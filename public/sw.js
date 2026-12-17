/* eslint-disable no-restricted-globals, no-console */
/* globals clients */
self.addEventListener('push', event => {
  let notification = event.data && event.data.json();
  if (!notification) return;

  event.waitUntil(
    clients
      .matchAll({ type: 'window', includeUncontrolled: true })
      .then(windowClients => {
        const targetUrl = notification.url || '';
        const focusedOnConversation = windowClients.some(client => {
          if (!client.focused) return false;
          const clientUrl = `${client.url}`.split('?')[0];
          const notificationUrl = `${targetUrl}`.split('?')[0];
          return notificationUrl && clientUrl === notificationUrl;
        });
        if (focusedOnConversation) return null;

        return self.registration.showNotification(notification.title, {
          body: notification.body,
          icon: notification.icon,
          tag: notification.tag,
          requireInteraction: true,
          data: {
            url: notification.url,
          },
        });
      })
  );
});

self.addEventListener('notificationclick', event => {
  let notification = event.notification;
  notification.close();

  event.waitUntil(
    clients
      .matchAll({ type: 'window', includeUncontrolled: true })
      .then(windowClients => {
        const targetUrl = new URL(
          notification.data?.url || '/',
          self.location.origin
        ).href;
        let matchingWindowClients = windowClients.filter(
          client => client.url === targetUrl
        );

        if (matchingWindowClients.length) {
          let firstWindow = matchingWindowClients[0];
          if (firstWindow && 'focus' in firstWindow) {
            firstWindow.focus();
            return;
          }
        }
        if (clients.openWindow) {
          clients.openWindow(targetUrl);
        }
      })
  );
});
