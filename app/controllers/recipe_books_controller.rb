class RecipeBooksController < ApplicationController
  before_action :set_recipe_book, only: %i[ show edit update destroy ]

  def index
    @recipe_books = current_user_books.recently_added.with_attached_cover_image.to_a
    @cooked_counts = Recipe.cooked.where(recipe_book: @recipe_books)
                           .group(:recipe_book_id).count

    with_denominator = @recipe_books.select(&:progress_available?)
    @recipes_total = with_denominator.sum(&:total_recipes_count)
    @cooked_total = with_denominator.sum { |book| @cooked_counts[book.id].to_i }
  end

  def show
    recipes = @recipe_book.recipes.by_name.includes(:cooking_records, :tags)
    @cooked_recipes, @not_cooked_recipes = recipes.partition(&:cooked?)
    @favorited_recipe_ids = Current.user.favorites.where(recipe: recipes).pluck(:recipe_id).to_set

    @recipe = @recipe_book.recipes.new
  end

  def new
    @recipe_book = current_user_books.new
  end

  def edit
  end

  def create
    @recipe_book = current_user_books.new(recipe_book_params)

    if @recipe_book.save
      redirect_to @recipe_book, notice: "「#{@recipe_book.title}」の旅を始めました"
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @recipe_book.update(recipe_book_params)
      redirect_to @recipe_book, notice: "更新しました"
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @recipe_book.destroy!
    redirect_to recipe_books_path, notice: "「#{@recipe_book.title}」を削除しました", status: :see_other
  end

  private
    def current_user_books
      Current.user.recipe_books
    end

    def set_recipe_book
      @recipe_book = current_user_books.find(params[:id])
    end

    def recipe_book_params
      params.expect(recipe_book: [ :title, :author, :total_recipes_count, :cover_image ])
    end
end
