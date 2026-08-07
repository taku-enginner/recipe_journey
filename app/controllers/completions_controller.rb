class CompletionsController < ApplicationController
  def show
    @recipe_book = Current.user.recipe_books.find(params[:recipe_book_id])

    redirect_to @recipe_book unless @recipe_book.completed?
  end
end
