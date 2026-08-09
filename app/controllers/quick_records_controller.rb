class QuickRecordsController < ApplicationController
  # 起点に出す「よく作る」の数。多すぎると探すより読むほうが遅くなる
  FREQUENT_LIMIT = 6

  def new
    @query = params[:q].to_s.strip
    @has_books = Current.user.recipe_books.exists?

    return unless @has_books

    if @query.present?
      @books_with_recipes = searched_recipes_grouped_by_book
    else
      @frequent_recipes = frequent_recipes
    end
  end

  def new_dish
    @recipe_books = Current.user.recipe_books.recently_added
    @cooking_record = CookingRecord.new(
      cooked_at: CookingRecord.default_cooked_at,
      recipe_name: params[:q].to_s.strip,
      recipe_book_id: @recipe_books.first&.id
    )
  end

  def create
    @recipe_books = Current.user.recipe_books.recently_added
    @cooking_record = CookingRecord.new(cooking_record_params.except(:recipe_name, :recipe_book_id))
    @cooking_record.recipe_name = cooking_record_params[:recipe_name]
    @cooking_record.recipe_book_id = cooking_record_params[:recipe_book_id]

    book = find_book
    name = @cooking_record.recipe_name.to_s.strip

    if book.nil? || name.blank?
      @cooking_record.errors.add(:recipe_book_id, :blank) if book.nil?
      @cooking_record.errors.add(:recipe_name, :blank) if name.blank?
      return render :new_dish, status: :unprocessable_content
    end

    recipe = book.recipes.find_or_create_by!(name: name)
    @cooking_record.recipe = recipe
    was_completed = book.completed?

    if @cooking_record.save
      if !was_completed && book.completed?
        redirect_to recipe_book_completion_path(book)
      else
        redirect_to recipe_book_recipe_path(book, recipe), notice: notice_for(book, recipe)
      end
    else
      render :new_dish, status: :unprocessable_content
    end
  end

  private
    def searched_recipes_grouped_by_book
      Current.user.recipes
             .includes(:recipe_book, :cooking_records)
             .where("recipes.name LIKE ?", "%#{sanitize_sql_like(@query)}%")
             .by_name
             .group_by(&:recipe_book)
    end

    # 検索していないときの初期表示。手で育てる印ではなく作った回数から自動で決まる
    def frequent_recipes
      # group + order を使うので includes は不可（eager_load が JOIN 先の列を
      # SELECT に足して only_full_group_by に触れる）。preload で別クエリにする
      Current.user.recipes
             .most_cooked
             .limit(FREQUENT_LIMIT)
             .preload(:recipe_book, :cooking_records)
    end

    def sanitize_sql_like(value)
      ActiveRecord::Base.sanitize_sql_like(value)
    end

    def find_book
      return nil if @cooking_record.recipe_book_id.blank?

      Current.user.recipe_books.find_by(id: @cooking_record.recipe_book_id)
    end

    def cooking_record_params
      params.expect(cooking_record: [
        :recipe_name, :recipe_book_id,
        :cooked_at, :rating, :comment, :image
      ])
    end

    def notice_for(book, recipe)
      if book.completed?
        "🎉 「#{book.title}」を完全制覇しました"
      elsif recipe.cooked_count == 1
        "「#{recipe.name}」を記録しました。はじめての1皿。"
      else
        "「#{recipe.name}」を記録しました（#{recipe.cooked_count}回目）"
      end
    end
end
