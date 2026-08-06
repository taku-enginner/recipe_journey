class FavoritesController < ApplicationController
  before_action :set_recipe

  def create
    Current.user.favorites.find_or_create_by!(recipe: @recipe)

    redirect_back_to_recipe
  end

  def destroy
    Current.user.favorites.find_by(recipe: @recipe)&.destroy

    redirect_back_to_recipe
  end

  private
    def set_recipe
      @recipe_book = Current.user.recipe_books.find(params[:recipe_book_id])
      @recipe = @recipe_book.recipes.find(params[:recipe_id])
    end

    def redirect_back_to_recipe
      redirect_back fallback_location: recipe_book_recipe_path(@recipe_book, @recipe),
                    status: :see_other
    end
end
