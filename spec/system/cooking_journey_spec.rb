require "rails_helper"

RSpec.describe "料理の旅", type: :system do
  let!(:user) { create(:user, email_address: "taku@example.com", password: "password") }

  it "本を登録してレシピを積み、記録すると達成率が上がる" do
    sign_in_as(user)

    expect(page).to have_content("レシピジャーニー")
    expect(page).to have_content("まだ1皿も記録がありません")

    click_on "レシピ本を登録する"
    fill_in "タイトル", with: "至高のパスタ"
    fill_in "著者", with: "リュウジ"
    fill_in "全レシピ数", with: 4
    click_on "旅を始める"

    expect(page).to have_content("至高のパスタ")
    expect(page).to have_content("0 / 4")
    expect(page).to have_content("あと 4 品")

    fill_in "レシピ名", with: "カルボナーラ"
    click_on "追加"
    expect(page).to have_content("まだ")
    expect(page).to have_content("カルボナーラ")

    fill_in "レシピ名", with: "ペペロンチーノ"
    click_on "追加"
    expect(page).to have_content("ペペロンチーノ")

    expect(page).to have_content("0 / 4")

    # 「まだ」の行は記録シートへ直行する。記録が0件のレシピ詳細には
    # 料理名と本のタイトルしか無いので経由させない
    click_on "カルボナーラ"
    expect(page).to have_content("作った記録をつける")

    choose "4"
    fill_in "感想", with: "少し塩味が強かった"
    click_on "記録する"

    expect(page).to have_content("はじめての1皿")
    expect(page).to have_content("1 回作った")
    expect(page).to have_content("少し塩味が強かった")

    click_on "至高のパスタ"
    expect(page).to have_content("1 / 4")
    expect(page).to have_content("あと 3 品")
    expect(page).to have_content("作った")

    click_on "ホーム"
    # 一度作った料理は常連料理の近道に並び、次からは★1回で記録できる
    expect(page).to have_content("また作った？")
    expect(page).to have_content("カルボナーラ")
    expect(page).to have_content("押すと")
  end
end
