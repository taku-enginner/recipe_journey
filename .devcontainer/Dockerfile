# Ruby のバージョンは mise.toml と本番の Dockerfile に合わせる
ARG RUBY_VERSION=4.0.6
FROM ghcr.io/rails/devcontainer/images/ruby:$RUBY_VERSION

USER root

# libvips は Active Storage の variant 用（本番の Dockerfile と同じ）。
# default-mysql-client は DB を直に覗くとき用（アプリ本体は trilogy なので無くても動く）。
# sqlite3 は移行タスクが古い本番データを読むために残してある。移行が済んだら消してよい。
# gh と node は Claude Code をこの中で動かすため。macOS だと Go 製の CLI が
# 証明書検証でサンドボックスに塞がれるが、Linux のここでは素直に動く。
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y libvips default-mysql-client sqlite3 gh nodejs npm && \
    rm -rf /var/lib/apt/lists/*

# このイメージの Ruby は mise 管理。ログインシェルは Debian の /etc/profile が
# PATH を上書きしてしまうので、profile.d 側にも shims を入れておく
RUN echo 'export PATH="/home/vscode/.local/share/mise/shims:/home/vscode/.npm-global/bin:$PATH"' \
      > /etc/profile.d/mise-shims.sh

# gem と Claude Code の状態は、ボリュームを当てる場所へ。
# イメージ側に vscode 所有で作っておかないと、空のボリュームが root 所有になる
RUN mkdir -p /bundle /home/vscode/.claude/projects && \
    chown -R vscode:vscode /bundle /home/vscode/.claude

USER vscode

# docker compose exec や非ログインシェルから ruby を引けるようにする。
# shims だけでは足りない: shim は mise 本体を呼ぶので、~/.local/bin も要る
# （無いと `bundle install` が "No such file or directory - mise" で落ちる）
ENV PATH="/home/vscode/.local/bin:/home/vscode/.local/share/mise/shims:/home/vscode/.npm-global/bin:${PATH}"
ENV BUNDLE_PATH="/bundle"

# Claude Code。自動更新が書き込めるように、root ではなく vscode の prefix に入れる
RUN npm config set prefix /home/vscode/.npm-global && \
    npm install -g @anthropic-ai/claude-code && \
    npm cache clean --force

# サーバをコンテナ外から見えるようにする
ENV BINDING="0.0.0.0"
