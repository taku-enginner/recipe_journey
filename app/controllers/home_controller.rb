class HomeController < ApplicationController
  allow_unauthenticated_access only: :show

  RECENT_LIMIT = 3
  # 「今の旅」に出す冊数と、その対象にする期間
  CURRENT_BOOKS_LIMIT = 2
  RECENT_WINDOW = 30.days

  def show
    return render :top unless authenticated?

    user = Current.user

    @dishes_this_month = user.dishes_this_month
    @dishes_total = user.dishes_total

    books = user.recipe_books
    @books_count = books.count

    # 終わった旅はホームに居座らせない。祝いは1回で終わり、以降は一覧の中にいる
    @current_books = books.recently_recorded(RECENT_WINDOW.ago.to_date)
                          .to_a
                          .reject(&:completed?)
                          .first(CURRENT_BOOKS_LIMIT)

    # 「ほかに n冊」。今の旅に出した分を引いた残り
    @other_books_count = @books_count - @current_books.size
    @completed_books_count = books.count(&:completed?)

    @recent_records = user.cooking_records
                          .recent_first
                          .limit(RECENT_LIMIT)
                          .includes(:image_attachment, recipe: :recipe_book)
  end
end
