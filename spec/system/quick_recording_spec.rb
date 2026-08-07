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

  it "お気に入りに入れると記録画面の初期表示に出る" do
    recipe = create(:recipe, recipe_book: book, name: "カルボナーラ")

    sign_in_as(user)

    # まず初期表示には出ない
    click_on "＋ 作った記録をつける"
    expect(page).not_to have_content("カルボナーラ")

    # レシピ詳細で ☆ を押す
    within("nav") { click_on "レシピ本" }
    click_on "至高のパスタ"
    click_on "カルボナーラ"
    click_on "☆"

    expect(page).to have_content("★")

    # 初期表示に出るようになり、そこから記録できる
    within("nav") { click_on "ホーム" }
    click_on "＋ 作った記録をつける"
    expect(page).to have_content("お気に入り")
    expect(page).to have_content("カルボナーラ")

    click_on "カルボナーラ"
    choose "4"
    click_on "記録する"

    expect(page).to have_content("1 回作った")
  end

  it "登録済みの料理は検索から選んで記録できる" do
    create(:recipe, recipe_book: book, name: "カルボナーラ")

    sign_in_as(user)

    click_on "＋ 作った記録をつける"
    fill_in "料理名で探す", with: "カルボ"
    click_on "探す" # JS なしの環境では submit で絞り込む
    click_on "カルボナーラ"

    expect(page).to have_content("カルボナーラ を記録")

    choose "4"
    click_on "記録する"

    expect(page).to have_content("1 回作った")
  end
end
