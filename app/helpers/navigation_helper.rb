module NavigationHelper
  # 「‹」の行き先を来た場所にする。
  # 本の詳細に固定していると、ホームのカルーセルから入った人が
  # 見たことのない画面に「戻る」ことになる。
  #
  # referer は安定しない（リロード・Turbo の復元で消える）ので、
  # 遷移元は ?from= で明示的に持つ。知らない値は既定に倒す。
  def back_to(default_path, default_label)
    case params[:from]
    when "home" then [ root_path, "ホーム" ]
    else [ default_path, default_label ]
    end
  end
end
