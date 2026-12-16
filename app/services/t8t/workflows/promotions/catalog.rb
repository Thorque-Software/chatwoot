require 'cgi'
require 'json'
require 'net/http'
require 'uri'

# Consulta las promociones publicadas del CPT `promociones` de WordPress.
# El endpoint público solo devuelve publicadas y además se pide status=publish
# de forma explícita; nunca se envían borradores.
class T8t::Workflows::Promotions::Catalog
  FIELDS = 'id,title,link,status'.freeze

  def initialize(config)
    @config = config
  end

  def search(query)
    endpoint = @config.promotion_endpoint
    return [] if endpoint.blank?

    uri = build_uri(endpoint, query)
    response = request(uri)
    return [] unless response.is_a?(Net::HTTPSuccess)

    parse(response.body).filter_map { |item| normalize(item, endpoint) }.first(@config.promotion_max_results)
  rescue StandardError => e
    Rails.logger.warn "T8t workflows promotions catalog: #{e.class} #{e.message}"
    []
  end

  private

  def build_uri(endpoint, query)
    uri = URI.parse(endpoint)
    params = {
      status: 'publish',
      per_page: @config.promotion_max_results,
      orderby: 'modified',
      order: 'desc',
      _fields: FIELDS
    }
    params[:search] = query if query.present?
    uri.query = [uri.query.presence, URI.encode_www_form(params)].compact.join('&')
    uri
  end

  def request(uri)
    http = Net::HTTP.new(uri.host, uri.port)
    http.use_ssl = uri.scheme == 'https'
    http.open_timeout = @config.promotion_timeout
    http.read_timeout = @config.promotion_timeout
    request = Net::HTTP::Get.new(uri.request_uri)
    request['Accept'] = 'application/json'
    request['User-Agent'] = 'Thorque CRM T8t Workflows'
    http.request(request)
  end

  def parse(body)
    parsed = JSON.parse(body)
    parsed.is_a?(Array) ? parsed : []
  rescue JSON::ParserError
    []
  end

  def normalize(item, endpoint)
    return unless item.is_a?(Hash)
    return unless item['status'] == 'publish'

    link = item['link'].to_s.strip
    title = item.dig('title', 'rendered').to_s
    return if title.blank? || link.blank?
    return unless allowed_link?(link, endpoint)

    { title: clean_title(title), link: link }
  end

  def clean_title(title)
    CGI.unescapeHTML(title.gsub(/<[^>]+>/, '')).squish
  end

  def allowed_link?(link, endpoint)
    uri = URI.parse(link)
    host = URI.parse(endpoint).host
    %w[http https].include?(uri.scheme) && uri.host.present? && (host.blank? || uri.host == host)
  rescue URI::InvalidURIError
    false
  end
end
