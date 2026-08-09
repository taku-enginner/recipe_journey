# つくりたい（🔖）。旅の残りに付ける印なので、作った時点で自動的に外れる
# （外すのは Recipe 側。ここは手で付け外しするときだけ通る）
class BookmarksController < ApplicationController
  before_action :set_recipe

  def create
    @recipe.update!(bookmarked: true)

    redirect_back_to_book
  end

  def destroy
    @recipe.update!(bookmarked: false)

    redirect_back_to_book
  end

  private
    def set_recipe
      @recipe_book = Current.user.recipe_books.find(params[:recipe_book_id])
      @recipe = @recipe_book.recipes.find(params[:recipe_id])
    end

    def redirect_back_to_book
      redirect_back fallback_location: recipe_book_path(@recipe_book), status: :see_other
    end
end
