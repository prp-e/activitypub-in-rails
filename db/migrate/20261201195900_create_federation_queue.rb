class CreateFederationQueue < ActiveRecord::Migration[8.1]
  def change
    create_table :activity_pub_followers do |t|
      t.references :user, null: false, foreign_key: true
      t.text :actor_id, null: false
      t.text :inbox_url, null: false
      t.text :follow_id, null: false
      t.datetime :revoked_at
      t.timestamps
    end

    add_index :activity_pub_followers, [ :user_id, :actor_id, :follow_id ],
      unique: true, name: "unique_remote_follow"
    add_index :activity_pub_followers, [ :user_id, :actor_id ],
      unique: true, where: "revoked_at IS NULL", name: "unique_active_remote_follower"

    create_table :activity_pub_deliveries do |t|
      t.references :activity_pub_follower, null: false, foreign_key: true
      t.jsonb :document, null: false
      t.string :activity_type, null: false
      t.integer :attempts, default: 0, null: false
      t.datetime :next_attempt_at, null: false
      t.datetime :delivered_at
      t.datetime :failed_at
      t.text :last_error
      t.timestamps
    end

    add_index :activity_pub_deliveries, [ :next_attempt_at, :id ],
      where: "delivered_at IS NULL AND failed_at IS NULL", name: "pending_activity_pub_deliveries"
  end
end
