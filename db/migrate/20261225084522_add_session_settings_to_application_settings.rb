class AddSessionSettingsToApplicationSettings < ActiveRecord::Migration[8.0]
  def change
    add_column :application_settings, :session_expire_delay, :integer, default: 10080, null: false
    add_column :application_settings, :sign_in_restrictions, :jsonb, default: {}, null: false
  end
end
