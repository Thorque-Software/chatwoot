# Administra únicamente las etiquetas de rubro configuradas y conserva el resto
# de las etiquetas de la conversación. Ante un texto ambiguo no decide.
class T8t::Reception::LabelService
  def initialize(conversation:, text:, config: T8t::Reception::Config.new(conversation))
    @conversation = conversation
    @text = text.to_s
    @config = config
  end

  def perform
    label = detect_label
    return if label.blank? || existing_rubro_label?

    @conversation.update_labels((@conversation.label_list + [label]).uniq)
  end

  private

  def rubro_labels
    @rubro_labels ||= @config.rubros.map { |rubro| rubro['label'].to_s }
  end

  def existing_rubro_label?
    @conversation.label_list.intersect?(rubro_labels)
  end

  def detect_label
    matches = @config.rubros.filter_map do |rubro|
      keyword = longest_keyword(rubro)
      [rubro['label'].to_s, keyword] if keyword
    end
    return if matches.empty?
    return matches.first.first if matches.size == 1

    resolve_ambiguous(matches)
  end

  def resolve_ambiguous(matches)
    longest = matches.max_by { |_, keyword| keyword.length }
    normalized = longest.last.downcase
    longest.first if matches.all? { |_, keyword| normalized.include?(keyword.downcase) }
  end

  def longest_keyword(rubro)
    text = normalized_text
    Array(rubro['keywords']).select { |keyword| text.include?(keyword.to_s.downcase) }.max_by(&:length)
  end

  def normalized_text
    @normalized_text ||= I18n.transliterate(@text.downcase)
  end
end
