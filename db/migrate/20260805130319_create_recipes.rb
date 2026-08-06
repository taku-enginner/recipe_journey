class CreateRecipes < ActiveRecord::Migration[8.1]
  def change
    create_table :recipes do |t|
      t.references :recipe_book, null: false, foreign_key: true
      t.string :name, null: false

      t.timestamps
    end
  end
end
