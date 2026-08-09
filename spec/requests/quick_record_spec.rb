require "rails_helper"

# ホームの「また作った？」から★を1回押すだけで記録が成立する経路。
# 料理名は分かっていて日付は今日なので、送るのは rating だけ。
RSpec.describe "1タップ記録", type: :request do
  let(:user) { create(:user) }
  let(:book) { create(:recipe_book, user: user, total_recipes_count: 10) }
  let(:recipe) { create(:recipe, recipe_book: book, name: "カルボナーラ") }

  before do
    sign_in(user)
    create(:cooking_record, recipe: recipe, cooked_at: 1.week.ago.to_date)
  end

  def quick_create(rating: 4)
    post recipe_book_recipe_cooking_records_path(book, recipe, quick: 1),
         params: { cooking_record: { rating: rating } },
         headers: { "Accept" => "text/vnd.turbo-stream.html" }
  end

  it "rating だけで記録でき、作った日はサーバーが今日を入れる" do
    expect { quick_create }.to change(CookingRecord, :count).by(1)

    expect(CookingRecord.last.cooked_at).to eq(Date.current)
    expect(CookingRecord.last.rating).to eq(4)
  end

  it "ページ全体ではなく、変わった3か所だけを差し替える" do
    quick_create

    expect(response.media_type).to eq("text/vnd.turbo-stream.html")
    expect(response.body).to include("quick_record_recipe_#{recipe.id}")
    expect(response.body).to include("home_counts")
    expect(response.body).to include("progress_recipe_book_#{book.id}")
    # 差し替えであってページ遷移ではない
    expect(response.body).to include("action=\"replace\"")
  end

  it "記録した直後のカードは取り消せる" do
    quick_create
    record = CookingRecord.last

    expect(response.body).to include("取り消す")

    expect {
      delete recipe_book_recipe_cooking_record_path(book, recipe, record, quick: 1),
             headers: { "Accept" => "text/vnd.turbo-stream.html" }
    }.to change(CookingRecord, :count).by(-1)

    # 記録前の状態に戻る
    expect(response.body).to include("押すと")
    expect(response.body).not_to include("取り消す")
  end

  it "確認ダイアログは挟まない（1タップを2タップに戻さない）" do
    get root_path

    card = response.body[/id="quick_record_recipe_#{recipe.id}".*?\z/m]
    expect(card).not_to include("turbo_confirm")
  end

  # 1タップ記録は「もう作ったことがある料理」にしか出ないので、
  # これで達成率が動くことはない（作った品数は増えない）。
  # 制覇の演出はここでは起こさず、その場の差し替えで終える。
  it "制覇済みの本でも全画面の演出に飛ばさず、その場で差し替える" do
    book.update!(total_recipes_count: 1)

    quick_create

    expect(response).to have_http_status(:ok)
    expect(response.media_type).to eq("text/vnd.turbo-stream.html")
    expect(response.body).not_to include("完全制覇")
  end

  it "JS が無い環境ではホームに戻す" do
    quick_create_without_turbo = -> {
      post recipe_book_recipe_cooking_records_path(book, recipe, quick: 1),
           params: { cooking_record: { rating: 3 } }
    }

    quick_create_without_turbo.call

    expect(response).to redirect_to(root_path)
  end

  it "他ユーザーのレシピには記録できない" do
    others_recipe = create(:recipe)

    post recipe_book_recipe_cooking_records_path(others_recipe.recipe_book, others_recipe, quick: 1),
         params: { cooking_record: { rating: 3 } }

    expect(response).to have_http_status(:not_found)
  end
end
