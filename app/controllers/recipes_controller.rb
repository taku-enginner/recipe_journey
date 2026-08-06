class RecipesController < ApplicationController
  before_action :set_recipe_book
  before_action :set_recipe, only: %i[ show edit update destroy ]

  def show
    @cooking_records = @recipe.cooking_records.recent_first.with_attached_image
    @favorited = @recipe.favorited_by?(Current.user)
  end

  def edit
    @available_tags = Current.user.tags.by_name
  end

  def create
    @recipe = @recipe_book.recipes.new(recipe_params)

    if @recipe.save
      redirect_to @recipe_book, notice: "「#{@recipe.name}」を追加しました"
    else
      redirect_to @recipe_book, alert: @recipe.errors.full_messages.to_sentence
    end
  end

  def update
    if @recipe.update(recipe_params)
      redirect_to recipe_book_recipe_path(@recipe_book, @recipe), notice: "更新しました"
    else
      @available_tags = Current.user.tags.by_name
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @recipe.destroy!
    redirect_to @recipe_book, notice: "「#{@recipe.name}」を削除しました", status: :see_other
  end

  private
    def set_recipe_book
      @recipe_book = Current.user.recipe_books.find(params[:recipe_book_id])
    end

    def set_recipe
      @recipe = @recipe_book.recipes.find(params[:id])
    end

    def recipe_params
      params.expect(recipe: [ :name, :new_tag_names, tag_ids: [] ])
    end
end
