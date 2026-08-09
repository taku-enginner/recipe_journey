require "rails_helper"

# Stimulus の挙動は rack_test では一切通らないので、実ブラウザで確認する。
RSpec.describe "JavaScript の挙動", type: :system, js: true do
  let!(:user) { create(:user, email_address: "taku@example.com", password: "password") }
  let!(:book) { create(:recipe_book, user: user, title: "至高のパスタ", total_recipes_count: 4) }

  before { sign_in_as(user) }

  describe "作った日の選択" do
    before do
      click_on "＋ 作った記録をつける"
      click_on "＋ 新しい料理を登録して記録"
    end

    it "初期状態で「今日」が選択されている" do
      today = find("button[data-date-choice-value-param='#{Date.current}']")

      expect(today[:class]).to include("bg-ink-800")
      expect(find("#cooking_record_cooked_at", visible: false).value).to eq(Date.current.to_s)
    end

    it "「昨日」を押すと選択が移り、hidden の値も変わる" do
      click_on "昨日"

      yesterday = find("button[data-date-choice-value-param='#{Date.current - 1}']")
      today = find("button[data-date-choice-value-param='#{Date.current}']")

      expect(yesterday[:class]).to include("bg-ink-800")
      expect(today[:class]).not_to include("bg-ink-800")
      expect(find("#cooking_record_cooked_at", visible: false).value).to eq((Date.current - 1).to_s)
    end

    it "ピッカーで選んだ日付が反映され、プリセットの選択が外れる" do
      other = Date.current - 5

      # ネイティブのカレンダー UI は操作できないので、input に値を入れて change を起こす
      execute_script(<<~JS)
        const picker = document.querySelector("#cooked_at_picker");
        picker.value = "#{other}";
        picker.dispatchEvent(new Event("change", { bubbles: true }));
      JS

      expect(find("#cooking_record_cooked_at", visible: false).value).to eq(other.to_s)
      expect(find("button[data-date-choice-value-param='#{Date.current}']")[:class]).not_to include("bg-ink-800")

      picker = find("[data-date-choice-target='pickerButton']")
      expect(picker[:class]).to include("bg-ink-800")
      # 📅 のままだと何日を選んだのか分からないので、日付を出す
      expect(picker).to have_text("#{other.month}/#{other.day}")
    end
  end

  describe "★の評価" do
    before do
      click_on "＋ 作った記録をつける"
      click_on "＋ 新しい料理を登録して記録"
    end

    it "タップすると左から塗られる" do
      all("label[data-rating-target='star']")[2].click # 3つ目

      stars = all("label[data-rating-target='star']")
      expect(stars[0][:class]).to include("text-yolk")
      expect(stars[1][:class]).to include("text-yolk")
      expect(stars[2][:class]).to include("text-yolk")
      expect(stars[3][:class]).to include("text-paper-400")
      expect(stars[4][:class]).to include("text-paper-400")
    end

    it "タップした値で記録できる" do
      select "至高のパスタ", from: "レシピ本"
      fill_in "料理名", with: "ボンゴレ"
      all("label[data-rating-target='star']")[3].click # 4つ目
      click_on "この内容で記録する"

      expect(page).to have_content("はじめての1皿")
      expect(CookingRecord.last.rating).to eq(4)
    end
  end

  describe "インクリメンタル検索" do
    it "入力すると submit せずに絞り込まれる" do
      create(:recipe, recipe_book: book, name: "カルボナーラ")
      create(:recipe, recipe_book: book, name: "ペペロンチーノ")

      click_on "＋ 作った記録をつける"
      fill_in "料理名で探す", with: "カルボ"

      expect(page).to have_content("カルボナーラ")
      expect(page).to have_no_content("ペペロンチーノ")
    end
  end

  describe "最近作った料理のカルーセル" do
    it "自動で次のカードへ進み、触ると止まる" do
      3.times do |i|
        recipe = create(:recipe, recipe_book: book, name: "パスタ#{i}")
        create(:cooking_record, recipe: recipe, cooked_at: i.days.ago.to_date)
      end

      visit root_path
      carousel = find("[data-controller='carousel']")

      # カード3枚は実機幅だと 66px しか溢れないため、スクロールできる余地を作る。
      # 見たいのはコントローラの挙動なので、幅だけ縮めて溢れを確実にする。
      carousel.evaluate_script("this.style.maxWidth = '200px'")
      start = carousel.evaluate_script("this.scrollLeft")

      # 自動再生は 4 秒間隔
      sleep 5
      moved = carousel.evaluate_script("this.scrollLeft")
      expect(moved).to be > start

      # 触ると止まる。クリックはカードのリンクを踏んで遷移するので pointerdown だけ起こす
      carousel.evaluate_script("this.dispatchEvent(new PointerEvent('pointerdown', { bubbles: true }))")
      carousel.evaluate_script("this.scrollLeft = 0")
      stopped = carousel.evaluate_script("this.scrollLeft")

      sleep 5
      expect(carousel.evaluate_script("this.scrollLeft")).to be_within(2).of(stopped)
    end
  end
end
