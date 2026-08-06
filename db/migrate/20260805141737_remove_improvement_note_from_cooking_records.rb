class RemoveImprovementNoteFromCookingRecords < ActiveRecord::Migration[8.1]
  def change
    remove_column :cooking_records, :improvement_note, :text
  end
end
