class T8t::Workflow < ApplicationRecord
  self.table_name = 't8t_workflows'

  belongs_to :account
  has_many :runs, class_name: 'T8t::WorkflowRun', foreign_key: :workflow_id, dependent: :destroy, inverse_of: :workflow

  validates :name, presence: true
  validate :definition_shape

  before_save :normalize_definition
  before_update :bump_version, if: :will_save_change_to_definition?

  def nodes
    Array(definition['nodes'])
  end

  def edges
    Array(definition['edges'])
  end

  def node(node_id)
    nodes.find { |item| item['id'].to_s == node_id.to_s }
  end

  def trigger_nodes
    nodes.select { |item| item['type'].to_s.start_with?('trigger.') }
  end

  def outgoing_edges(node_id, outcome = 'default')
    candidates = edges.select { |edge| edge['source'].to_s == node_id.to_s }
    exact = candidates.find { |edge| edge['sourceHandle'].to_s == outcome.to_s }
    return exact if exact

    return nil unless outcome.to_s == 'default'

    candidates.find { |edge| edge['sourceHandle'].blank? || edge['sourceHandle'].to_s == 'default' }
  end

  private

  def normalize_definition
    value = definition.is_a?(Hash) ? definition.deep_dup.deep_stringify_keys : {}
    value['nodes'] = Array(value['nodes']).select { |node| node.is_a?(Hash) }.map do |node|
      node.deep_stringify_keys.merge(
        'id' => node['id'].to_s,
        'type' => node['type'].to_s,
        'name' => node['name'].to_s.presence || node['type'].to_s,
        'config' => (node['config'].is_a?(Hash) ? node['config'].deep_stringify_keys : {}),
        'position' => {
          'x' => (node.dig('position', 'x') || 80).to_i,
          'y' => (node.dig('position', 'y') || 80).to_i
        }
      )
    end
    value['edges'] = Array(value['edges']).select { |edge| edge.is_a?(Hash) }.map do |edge|
      edge.deep_stringify_keys.slice('id', 'source', 'sourceHandle', 'target', 'targetHandle').transform_values(&:to_s)
    end
    self.definition = value
  end

  def definition_shape
    raw = definition
    return errors.add(:definition, 'must be an object') unless raw.is_a?(Hash)

    nodes = raw['nodes']
    edges = raw['edges']
    errors.add(:definition, 'nodes must be an array') unless nodes.is_a?(Array)
    errors.add(:definition, 'edges must be an array') unless edges.is_a?(Array)
    return unless nodes.is_a?(Array) && edges.is_a?(Array)

    ids = nodes.filter_map { |node| node['id'].to_s if node.is_a?(Hash) }
    errors.add(:definition, 'node ids must be unique') unless ids.uniq.size == ids.size
    known = ids.to_set
    return unless edges.any? { |edge| !edge.is_a?(Hash) || !known.include?(edge['source'].to_s) || !known.include?(edge['target'].to_s) }

    errors.add(:definition, 'edges must point to existing nodes')
  end

  def bump_version
    self.version = version.to_i + 1
  end
end
