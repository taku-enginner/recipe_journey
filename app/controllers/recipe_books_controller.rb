class RecipeBooksController < ApplicationController
  before_action :set_recipe_book, only: %i[ show edit update destroy ]

  # 検索欄は冊数がこれを超えたときだけ出す。少ないうちは欄のほうが邪魔になる
  SEARCH_THRESHOLD = 10

  def index
    all_books = current_user_books.recently_added.with_attached_cover_image.to_a
    @books_count = all_books.size
    @searchable = @books_count > SEARCH_THRESHOLD
    @query = params[:q].to_s.strip if @searchable

    @recipe_books = if @query.present?
      all_books.select { |book| book.title.include?(@query) }
    else
      all_books
    end

    # 集計は検索で絞る前の全冊で取る（ヘッダーの「n冊 ・ x / y 品」は総数のまま）
    @cooked_counts = Recipe.cooked.where(recipe_book: all_books)
                           .group(:recipe_book_id).count
    recorded_ids = CookingRecord.joins(:recipe)
                                .where(recipes: { recipe_book: all_books })
                                .distinct.pluck("recipes.recipe_book_id").to_set

    # 積読・旅の途中・終わった旅は意味が違うので、同じ並びに混ぜない
    @completed_books, rest = @recipe_books.partition(&:completed?)
    @unstarted_books, @ongoing_books = rest.partition { |book| !recorded_ids.include?(book.id) }

    with_denominator = all_books.select(&:progress_available?)
    @recipes_total = with_denominator.sum(&:total_recipes_count)
    @cooked_total = with_denominator.sum { |book| @cooked_counts[book.id].to_i }
  end

  def show
    recipes = @recipe_book.recipes.preload(:cooking_records, :tags)

    # 「まだ」が旅の残り。減っていくことが進捗そのものなので、作った より先に出す
    @not_cooked_recipes = recipes.not_cooked.bookmarked_first.to_a
    @cooked_recipes = recipes.cooked.recently_cooked.to_a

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
