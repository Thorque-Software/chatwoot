# Administra únicamente las etiquetas configuradas y conserva el resto de las
# etiquetas de la conversación. Ante un texto ambiguo no decide.
class T8t::Workflows::KeywordLabelService
  def initialize(conversation:, text:, rules:)
    @conversation = conversation
    @text = text.to_s
    @rules = Array(rules).select { |rule| rule.is_a?(Hash) && rule['label'].present? && Array(rule['keywords']).any? }
  end

  def perform
    label = detect_label
    return if label.blank? || existing_label?

    @conversation.update_labels((@conversation.label_list + [label]).uniq)
    label
  end

  private

  def rule_labels
    @rules.map { |rule| rule['label'].to_s }
  end

  def existing_label?
    @conversation.label_list.intersect?(rule_labels)
  end

  def detect_label
    matches = @rules.filter_map do |rule|
      keyword = longest_keyword(rule)
      [rule['label'].to_s, keyword] if keyword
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

  def longest_keyword(rule)
    text = normalized_text
    Array(rule['keywords']).select { |keyword| text.include?(keyword.to_s.downcase) }.max_by(&:length)
  end

  def normalized_text
    @normalized_text ||= I18n.transliterate(@text.downcase)
  end
end
