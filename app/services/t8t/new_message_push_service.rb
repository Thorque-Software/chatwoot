# Web Push gratuito (VAPID propio) para el módulo new_message_notifications.
# Envía la notificación aunque el CRM esté cerrado o el celular bloqueado.
class T8t::NewMessagePushService
  MAX_PREVIEW_LENGTH = 140
  DEFAULT_ICON = '/android-icon-192x192.png'.freeze

  pattr_initialize [:message!]

  def perform
    return unless deliverable?
    return unless config['enabled'] == true
    return unless inbox_selected?
    return if subscriptions.empty?

    subscriptions.each { |subscription| send_browser_push(subscription) }
  end

  private

  delegate :account, :conversation, :sender, to: :message

  def config
    @config ||= T8t::Setting.for(account).module_config(:new_message_notifications)
  end

  def deliverable?
    message.present? && message.incoming? && !message.private? && !message.activity? &&
      message.sender_type == 'Contact' && conversation.present? && !conversation.pending?
  end

  def inbox_selected?
    inbox_ids = Array(config['inbox_ids']).map(&:to_i).reject(&:zero?)
    inbox_ids.empty? || inbox_ids.include?(conversation.inbox_id)
  end

  def subscriptions
    @subscriptions ||= NotificationSubscription.browser_push
                                               .where(user_id: conversation.inbox.members.select(:id))
  end

  def locale
    account.locale.presence || I18n.default_locale
  end

  def sender_name
    sender&.name.presence || sender&.phone_number.to_s
  end

  def title
    name = sender_name.to_s.strip
    return I18n.t('t8t.new_message_push.title', locale: locale) if name.blank?

    I18n.t('t8t.new_message_push.title_with_name', name: name, locale: locale)
  end

  def body
    return I18n.t('t8t.new_message_push.body_without_preview', locale: locale) if config['show_preview'] == false

    content = message.content.to_s.strip
    return truncate(content) if content.present?
    return I18n.t('t8t.new_message_push.attachment', locale: locale) if message.attachments.any?

    I18n.t('t8t.new_message_push.empty_body', locale: locale)
  end

  def truncate(content)
    return content if content.length <= MAX_PREVIEW_LENGTH

    "#{content[0, MAX_PREVIEW_LENGTH - 1].rstrip}…"
  end

  def push_url
    @push_url ||= "#{frontend_origin}/app/accounts/#{account.id}/conversations/#{conversation.display_id}"
  end

  def frontend_origin
    configured = ENV.fetch('FRONTEND_URL', nil).presence
    return normalize_origin(configured) if configured

    "#{request_protocol}://#{request_host}"
  end

  def normalize_origin(url)
    origin = url.delete_suffix('/')
    origin.start_with?('http://', 'https://') ? origin : "https://#{origin}"
  end

  def request_protocol
    Rails.application.routes.default_url_options[:protocol].presence || 'https'
  end

  def request_host
    Rails.application.routes.default_url_options[:host].presence || 'localhost'
  end

  def icon_url
    sender&.avatar_url.presence || "#{frontend_origin}#{DEFAULT_ICON}"
  end

  def push_message
    {
      title: title,
      body: body,
      icon: icon_url,
      tag: "t8t-message-#{account.id}-#{conversation.display_id}",
      url: push_url
    }
  end

  def browser_push_payload(subscription)
    {
      message: JSON.generate(push_message),
      endpoint: subscription.subscription_attributes['endpoint'],
      p256dh: subscription.subscription_attributes['p256dh'],
      auth: subscription.subscription_attributes['auth'],
      vapid: {
        subject: frontend_origin,
        public_key: VapidService.public_key,
        private_key: VapidService.private_key
      },
      ssl_timeout: 5,
      open_timeout: 5,
      read_timeout: 5
    }
  end

  def send_browser_push(subscription)
    return unless VapidService.public_key

    WebPush.payload_send(**browser_push_payload(subscription))
  rescue WebPush::ExpiredSubscription, WebPush::InvalidSubscription, WebPush::Unauthorized => e
    Rails.logger.info("T8t new message push subscription expired: #{e.message}")
    subscription.destroy!
  rescue WebPush::TooManyRequests => e
    Rails.logger.warn("T8t new message push rate limited for subscription #{subscription.id}: #{e.message}")
  rescue Errno::ECONNRESET, Net::OpenTimeout, Net::ReadTimeout, Socket::ResolutionError => e
    Rails.logger.error("T8t new message push network error: #{e.message}")
  rescue StandardError => e
    Rails.logger.error("T8t new message push failed: #{e.class.name}: #{e.message}")
  end
end
