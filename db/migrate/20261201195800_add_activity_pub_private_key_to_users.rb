class AddActivityPubPrivateKeyToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :activity_pub_private_key, :text
  end
end
