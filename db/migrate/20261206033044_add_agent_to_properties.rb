class AddAgentToProperties < ActiveRecord::Migration[8.1]
  def up
    add_reference :properties, :agent, foreign_key: { to_table: :users }

    # Every existing listing goes to the first owner, then the column is locked down.
    execute <<~SQL.squish
      UPDATE properties
      SET agent_id = (SELECT id FROM users WHERE role = 'owner' ORDER BY id LIMIT 1)
    SQL

    change_column_null :properties, :agent_id, false
  end

  def down
    remove_reference :properties, :agent, foreign_key: { to_table: :users }
  end
end
