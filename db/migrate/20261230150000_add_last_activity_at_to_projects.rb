class AddLastActivityAtToProjects < ActiveRecord::Migration[8.0]
  def up
    add_column :projects, :last_activity_at, :datetime, default: -> { 'CURRENT_TIMESTAMP' }, null: false
    execute 'UPDATE projects SET last_activity_at = updated_at'
    add_index :projects, :last_activity_at
  end

  def down
    remove_index :projects, :last_activity_at
    remove_column :projects, :last_activity_at
  end
end
