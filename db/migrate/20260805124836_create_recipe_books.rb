class CreateRecipeBooks < ActiveRecord::Migration[8.1]
  def change
    create_table :recipe_books do |t|
      t.references :user, null: false, foreign_key: true
      t.string :title, null: false
      t.string :author
      t.integer :total_recipes_count

      t.timestamps
    end
  end
end
