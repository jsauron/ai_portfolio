# frozen_string_literal: true

class RemoveDeviseUsersAddVisitorTokenToChats < ActiveRecord::Migration[8.1]
  def up
    add_column :chats, :visitor_token, :string

    execute <<-SQL.squish
      UPDATE chats
      SET visitor_token = 'migrated-user-' || user_id::text
      WHERE visitor_token IS NULL
    SQL

    change_column_null :chats, :visitor_token, false
    add_index :chats, :visitor_token

    remove_reference :chats, :user, foreign_key: true

    drop_table :users, if_exists: true
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
