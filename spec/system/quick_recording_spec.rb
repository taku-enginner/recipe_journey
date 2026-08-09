require "rails_helper"

RSpec.describe "ホームから記録する", type: :system do
  let!(:user) { create(:user, email_address: "taku@example.com", password: "password") }
  let!(:book) { create(:recipe_book, user: user, title: "至高のパスタ", total_recipes_count: 4) }

  it "未登録の料理をホームから2画面で記録できる" do
    sign_in_as(user)

    click_on "＋ 作った記録をつける"
    expect(page).to have_content("どの料理を作った？")
    expect(page).to have_content("料理名を入力して探すか")

    click_on "＋ 新しい料理を登録して記録"

    select "至高のパスタ", from: "レシピ本"
    fill_in "料理名", with: "ボンゴレ"
    choose "5"
    fill_in "感想", with: "あさりが良かった"
    click_on "記録する"

    expect(page).to have_content("はじめての1皿")
    expect(page).to have_content("ボンゴレ")
    expect(page).to have_content("1 回作った")
    expect(page).to have_content("あさりが良かった")

    within("nav") { click_on "ホーム" }
    expect(page).to have_content("1 / 4 品")
    expect(page).to have_content("あと 3 品")
  end

  # 手で育てる印はやめ、一度作れば「よく作る」に自動で並ぶようにした
  it "一度作った料理は記録画面の初期表示（よく作る）に出る" do
    create(:recipe, recipe_book: book, name: "カルボナーラ")

    sign_in_as(user)

    # まだ作っていないので初期表示には出ない
    click_on "＋ 作った記録をつける"
    expect(page).not_to have_content("カルボナーラ")

    # 検索から1回記録する
    fill_in "料理名で探す", with: "カルボ"
    click_on "探す"
    click_on "カルボナーラ"
    choose "4"
    click_on "記録する"

    expect(page).to have_content("1 回作った")

    # 以降は検索しなくても初期表示に出る
    within("nav") { click_on "ホーム" }
    click_on "＋ 作った記録をつける"

    expect(page).to have_content("よく作る")
    expect(page).to have_content("カルボナーラ")
  end

  it "登録済みの料理は検索から選んで記録できる" do
    create(:recipe, recipe_book: book, name: "カルボナーラ")

    sign_in_as(user)

    click_on "＋ 作った記録をつける"
    fill_in "料理名で探す", with: "カルボ"
    click_on "探す" # JS なしの環境では submit で絞り込む
    click_on "カルボナーラ"

    # 入口が2つあることは見せない。どの入口から来ても同じシートで、
    # 今どの料理を記録中かはコンテキストチップが示す
    expect(page).to have_content("作った記録をつける")
    expect(page).to have_content("カルボナーラ")
    expect(page).to have_link("変更")

    choose "4"
    click_on "記録する"

    expect(page).to have_content("1 回作った")
  end
end
