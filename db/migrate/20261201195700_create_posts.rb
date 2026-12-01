class CreatePosts < ActiveRecord::Migration[8.1]
  def change
    create_table :posts do |t|
      t.references :user, null: false, foreign_key: true
      t.uuid :public_id, null: false
      t.text :body, null: false
      t.timestamps
    end

    add_index :posts, :public_id, unique: true
    add_index :posts, [ :created_at, :id ]
  end
end
