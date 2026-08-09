require "rails_helper"

RSpec.describe ProgressHelper, type: :helper do
  describe "#progress_cells" do
    # 30マスに正規化していた頃は「1品作ってもマスが増えない本」ができて
    # 作った手応えが消えていた。1マス=1品にしてそれを無くしている
    it "総数ぶんのマスを並べ、作った品数だけ埋める" do
      book = create(:recipe_book, total_recipes_count: 100)
      3.times { create(:cooking_record, recipe: create(:recipe, recipe_book: book)) }

      expect(helper.progress_cells(book)).to eq([ 3, 97 ])
    end

    it "1品作るとマスが1つ増える" do
      book = create(:recipe_book, total_recipes_count: 100)
      create(:cooking_record, recipe: create(:recipe, recipe_book: book))
      before, = helper.progress_cells(book)

      create(:cooking_record, recipe: create(:recipe, recipe_book: book))

      after, = helper.progress_cells(book.reload)
      expect(after).to eq(before + 1)
    end

    it "自己申告の総数より多く作っても、はみ出さず全部埋まる" do
      book = create(:recipe_book, total_recipes_count: 2)
      3.times { create(:cooking_record, recipe: create(:recipe, recipe_book: book)) }

      expect(helper.progress_cells(book)).to eq([ 2, 0 ])
    end
  end

  describe "#stamp_cells" do
    it "総数が無い本は作った品数だけ数える（破線のマスはビュー側で足す）" do
      book = create(:recipe_book, :without_total)
      2.times { create(:cooking_record, recipe: create(:recipe, recipe_book: book)) }

      expect(helper.stamp_cells(book)).to eq(2)
    end
  end

  describe "#progress_cell_size" do
    it "総数が増えるほどマスを小さくする（行数が増えすぎないように）" do
      expect(helper.progress_cell_size(40)).to be > helper.progress_cell_size(100)
      expect(helper.progress_cell_size(100)).to be > helper.progress_cell_size(300)
    end
  end
end
