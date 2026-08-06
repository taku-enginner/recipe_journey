class HomeController < ApplicationController
  RECENT_LIMIT = 3

  def show
    user = Current.user

    @dishes_this_month = user.dishes_this_month
    @dishes_total = user.dishes_total

    @recipe_books = user.recipe_books.recently_added
    @recent_records = user.cooking_records
                          .recent_first
                          .limit(RECENT_LIMIT)
                          .includes(:image_attachment, recipe: :recipe_book)
  end
end
