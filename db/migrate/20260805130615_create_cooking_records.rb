class CreateCookingRecords < ActiveRecord::Migration[8.1]
  def change
    create_table :cooking_records do |t|
      t.references :recipe, null: false, foreign_key: true

      t.date :cooked_at, null: false
      t.integer :rating, null: false
      t.text :comment
      t.text :improvement_note

      t.timestamps
    end

    add_index :cooking_records, :cooked_at
  end
end
