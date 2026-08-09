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

  describe "フロー画面のシート" do
    it "背後のホームを残したまま開き、✕ で閉じるとホームに戻る" do
      click_on "＋ 作った記録をつける"

      # シートが開いても、背後のホームはそのまま残っている
      expect(page).to have_content("どの料理を作った？")
      expect(page).to have_content("今月")
      expect(page).to have_current_path(new_record_path)

      find("a[aria-label='やめる']").click

      expect(page).to have_no_content("どの料理を作った？")
      expect(page).to have_current_path(root_path)
    end

    it "背景を押しても閉じる" do
      click_on "＋ 作った記録をつける"
      expect(page).to have_content("どの料理を作った？")

      # シートの外側（覆っている面）そのものを押す
      execute_script(<<~JS)
        const overlay = document.querySelector("[data-controller='sheet']");
        overlay.dispatchEvent(new MouseEvent("click", { bubbles: true }));
      JS

      expect(page).to have_current_path(root_path)
    end

    it "グラバーを押しても閉じる" do
      click_on "＋ 作った記録をつける"

      find("button[aria-label='閉じる']").click

      expect(page).to have_current_path(root_path)
    end

    it "開いている間は背後をスクロールさせない" do
      expect(page.evaluate_script("document.body.style.overflow")).to eq("")

      click_on "＋ 作った記録をつける"
      expect(page).to have_content("どの料理を作った？")

      expect(page.evaluate_script("document.body.style.overflow")).to eq("hidden")
    end

    it "入力済みで閉じても確認は出さず、破棄の帯から戻せる" do
      click_on "＋ 作った記録をつける"
      click_on "＋ 新しい料理を登録して記録"
      fill_in "料理名", with: "ボンゴレ"

      find("button[aria-label='閉じる']").click

      # 確認ダイアログは挟まない。閉じたあとに帯で受ける
      expect(page).to have_current_path(root_path)
      expect(page).to have_content("破棄しました")

      click_on "戻す"

      # 閉じる直前の入力ごと開き直す
      expect(page).to have_field("料理名", with: "ボンゴレ")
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

  describe "送信の失敗" do
    it "握りつぶさず帯で伝えて、そのまま再送できる" do
      recipe = create(:recipe, recipe_book: book, name: "パスタ0")
      create(:cooking_record, recipe: recipe)
      visit root_path

      # 電波が悪い場所を再現する。1回目だけ失敗させる
      execute_script(<<~JS)
        window.originalFetch = window.fetch
        window.failOnce = true
        window.fetch = (...args) => {
          if (window.failOnce) { window.failOnce = false; return Promise.reject(new Error("offline")) }
          return window.originalFetch(...args)
        }
      JS

      before_count = CookingRecord.count

      within("#quick_record_recipe_#{recipe.id}") do
        find("button[name='cooking_record[rating]'][value='4']").click
      end

      expect(page).to have_content("記録できませんでした")
      expect(CookingRecord.count).to eq(before_count)

      click_on "もう一度"

      expect(page).to have_content("記録しました")
      expect(CookingRecord.count).to eq(before_count + 1)
    end
  end

  describe "また作った？のカルーセル" do
    before do
      3.times do |i|
        recipe = create(:recipe, recipe_book: book, name: "パスタ#{i}")
        create_list(:cooking_record, 3 - i, recipe: recipe)
      end
    end

    it "自動で次のカードへ進み、触ると止まる" do
      visit root_path
      track = find("[data-carousel-target='track']")

      # カード3枚は実機幅だと少ししか溢れないため、スクロールできる余地を作る。
      # 見たいのはコントローラの挙動なので、幅だけ縮めて溢れを確実にする。
      track.evaluate_script("this.style.maxWidth = '200px'")
      start = track.evaluate_script("this.scrollLeft")

      # 自動再生は 4 秒間隔
      sleep 5
      moved = track.evaluate_script("this.scrollLeft")
      expect(moved).to be > start

      # 触ると止まる。クリックはカードのリンクを踏んで遷移するので pointerdown だけ起こす
      track.evaluate_script("this.dispatchEvent(new PointerEvent('pointerdown', { bubbles: true }))")
      # scroll-smooth が効いているので、戻し切るのを待ってから基準を取る
      track.evaluate_script("this.scrollLeft = 0")
      sleep 1
      stopped = track.evaluate_script("this.scrollLeft")

      sleep 5
      expect(track.evaluate_script("this.scrollLeft")).to be_within(2).of(stopped)
    end

    it "★を押すと確認を挟まずその場で記録され、取り消せる" do
      card = "#quick_record_recipe_#{Recipe.find_by(name: "パスタ0").id}"
      before_count = CookingRecord.count

      visit root_path

      within(card) do
        # ★は5つとも見た目が同じなので value で選ぶ
        find("button[name='cooking_record[rating]'][value='3']").click
        expect(page).to have_content("記録しました")
      end

      expect(CookingRecord.count).to eq(before_count + 1)
      # 画面遷移していない（ホームのまま）
      expect(page).to have_content("今の旅")

      within(card) do
        click_on "取り消す"
        expect(page).to have_content("押すと")
      end

      expect(CookingRecord.count).to eq(before_count)
    end
  end
end
