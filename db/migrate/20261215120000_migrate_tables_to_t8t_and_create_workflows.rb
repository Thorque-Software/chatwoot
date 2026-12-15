class MigrateTablesToT8tAndCreateWorkflows < ActiveRecord::Migration[7.1]
  TABLE_RENAMES = {
    arroyo_settings: :t8t_settings,
    arroyo_assignment_events: :t8t_assignment_events,
    arroyo_post_sale_purchases: :t8t_post_sale_purchases,
    arroyo_follow_ups: :t8t_follow_ups,
    arroyo_social_channels: :t8t_social_channels,
    arroyo_social_comments: :t8t_social_comments,
    arroyo_social_replies: :t8t_social_replies,
    arroyo_opportunities: :t8t_opportunities,
    arroyo_opportunity_events: :t8t_opportunity_events,
    thorque_account_configs: :t8t_account_configs
  }.freeze

  def up
    TABLE_RENAMES.each do |old_name, new_name|
      rename_table old_name, new_name if table_exists?(old_name) && !table_exists?(new_name)
    end
    copy_json_keys('messages', 'content_attributes')
    copy_json_keys('t8t_opportunity_events', 'data') if table_exists?(:t8t_opportunity_events)
    create_workflows
  end

  def down
    drop_table :t8t_workflow_run_steps if table_exists?(:t8t_workflow_run_steps)
    drop_table :t8t_workflow_runs if table_exists?(:t8t_workflow_runs)
    drop_table :t8t_workflows if table_exists?(:t8t_workflows)
    TABLE_RENAMES.each do |old_name, new_name|
      rename_table new_name, old_name if table_exists?(new_name) && !table_exists?(old_name)
    end
  end

  private

  # Keep legacy arroyo_* keys while adding the t8t_* aliases so existing n8n workflows keep working.
  # Some legacy rows contain scalar JSON values instead of objects; only object rows have keys to copy.
  def copy_json_keys(table, column)
    safe_json = "CASE WHEN jsonb_typeof(#{table}.#{column}::jsonb) = 'object' THEN #{table}.#{column}::jsonb ELSE '{}'::jsonb END"
    execute <<~SQL
      UPDATE #{table}
      SET #{column} = (
        CASE WHEN jsonb_typeof(#{table}.#{column}::jsonb) = 'object' THEN #{table}.#{column}::jsonb ELSE '{}'::jsonb END
        || (
          SELECT COALESCE(jsonb_object_agg('t8t_' || substring(key from 8), value), '{}'::jsonb)
          FROM jsonb_each(#{safe_json})
          WHERE left(key, 7) = 'arroyo_'
        )
      )::json
      WHERE #{table}.#{column} IS NOT NULL
        AND jsonb_typeof(#{table}.#{column}::jsonb) = 'object'
        AND EXISTS (
          SELECT 1 FROM jsonb_object_keys(#{safe_json}) AS k WHERE left(k, 7) = 'arroyo_'
        )
    SQL
  end

  def create_workflows
    create_table :t8t_workflows do |t|
      t.references :account, null: false, foreign_key: true
      t.string :name, null: false
      t.text :description
      t.boolean :enabled, null: false, default: false
      t.integer :version, null: false, default: 1
      t.jsonb :definition, null: false, default: { 'nodes' => [], 'edges' => [] }
      t.timestamps
    end
    add_index :t8t_workflows, %i[account_id name]

    create_table :t8t_workflow_runs do |t|
      t.references :account, null: false, foreign_key: true
      t.references :workflow, null: false, foreign_key: { to_table: :t8t_workflows, on_delete: :cascade }
      t.string :status, null: false, default: 'pending'
      t.string :trigger_type
      t.jsonb :context, null: false, default: {}
      t.jsonb :trigger_payload, null: false, default: {}
      t.string :resume_node_id
      t.datetime :resume_at
      t.datetime :started_at
      t.datetime :finished_at
      t.text :error
      t.timestamps
    end
    add_index :t8t_workflow_runs, %i[workflow_id status]

    create_table :t8t_workflow_run_steps do |t|
      t.references :workflow_run, null: false, foreign_key: { to_table: :t8t_workflow_runs, on_delete: :cascade }
      t.string :node_id, null: false
      t.string :node_type, null: false
      t.string :status, null: false, default: 'running'
      t.jsonb :input, null: false, default: {}
      t.jsonb :output, null: false, default: {}
      t.text :error
      t.datetime :started_at
      t.datetime :finished_at
      t.timestamps
    end
    add_index :t8t_workflow_run_steps, %i[workflow_run_id node_id], name: 'index_t8t_workflow_run_steps_on_run_and_node'
  end
end
