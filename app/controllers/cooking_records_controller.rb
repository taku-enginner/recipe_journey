class CookingRecordsController < ApplicationController
  before_action :set_recipe
  before_action :set_cooking_record, only: %i[ edit update destroy ]

  def new
    @cooking_record = @recipe.cooking_records.new(cooked_at: CookingRecord.default_cooked_at)
  end

  def edit
  end

  def create
    @cooking_record = @recipe.cooking_records.new(cooking_record_params)
    # 1タップ記録は rating しか送らない。作った日はここで入れる
    # （端末の時計に依存させない）
    @cooking_record.cooked_at = CookingRecord.default_cooked_at if quick?
    was_completed = @recipe_book.completed?

    if @cooking_record.save
      # カルーセルの中では祝わない。制覇したら全画面へ送る
      newly_completed = !was_completed && @recipe_book.completed?

      if quick? && !newly_completed
        render_quick_update
      elsif newly_completed
        redirect_to recipe_book_completion_path(@recipe_book)
      else
        redirect_to recipe_path_for(@recipe), notice: notice_for_create
      end
    else
      render :new, status: :unprocessable_content
    end
  end

  def update
    if @cooking_record.update(cooking_record_params)
      redirect_to recipe_path_for(@recipe), notice: "記録を更新しました"
    else
      render :edit, status: :unprocessable_content
    end
  end

  def destroy
    @cooking_record.destroy!

    if quick?
      render_quick_update
    else
      redirect_to recipe_path_for(@recipe), notice: "記録を削除しました", status: :see_other
    end
  end

  private
    def set_recipe
      @recipe_book = Current.user.recipe_books.find(params[:recipe_book_id])
      @recipe = @recipe_book.recipes.find(params[:recipe_id])
    end

    def set_cooking_record
      @cooking_record = @recipe.cooking_records.find(params[:id])
    end

    def cooking_record_params
      params.expect(cooking_record: [ :cooked_at, :rating, :comment, :image ])
    end

    def quick?
      params[:quick].present?
    end

    # カード・今月の皿数・本の進捗だけを差し替える。
    # ページ全体を描き直すとスクロール位置が飛んで、記録した実感が消える。
    # JS が無い環境ではホームへ戻す（Turbo Stream を解釈できないため）
    def render_quick_update
      @recipe.reload

      respond_to do |format|
        format.turbo_stream
        format.html { redirect_to root_path }
      end
    end

    def recipe_path_for(recipe)
      recipe_book_recipe_path(@recipe_book, recipe)
    end

    def notice_for_create
      if @recipe_book.completed?
        "🎉 「#{@recipe_book.title}」を完全制覇しました"
      elsif @recipe.cooked_count == 1
        "「#{@recipe.name}」を記録しました。はじめての1皿。"
      else
        "「#{@recipe.name}」を記録しました（#{@recipe.cooked_count}回目）"
      end
    end
end
