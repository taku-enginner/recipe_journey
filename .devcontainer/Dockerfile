# Ruby のバージョンは mise.toml と本番の Dockerfile に合わせる
ARG RUBY_VERSION=4.0.6
FROM ghcr.io/rails/devcontainer/images/ruby:$RUBY_VERSION

USER root

# libvips は Active Storage の variant 用（本番の Dockerfile と同じ）
RUN apt-get update -qq && \
    apt-get install --no-install-recommends -y libvips sqlite3 && \
    rm -rf /var/lib/apt/lists/*

# このイメージの Ruby は mise 管理。ログインシェルは Debian の /etc/profile が
# PATH を上書きしてしまうので、profile.d 側にも shims を入れておく
RUN echo 'export PATH="/home/vscode/.local/share/mise/shims:$PATH"' \
      > /etc/profile.d/mise-shims.sh

# gem はコンテナを作り直しても残るように、ボリュームを当てる場所へ入れる
RUN mkdir -p /bundle && chown vscode:vscode /bundle

USER vscode

# docker exec や非ログインシェルから ruby を引けるようにする
ENV PATH="/home/vscode/.local/share/mise/shims:${PATH}"
ENV BUNDLE_PATH="/bundle"

# サーバをコンテナ外から見えるようにする
ENV BINDING="0.0.0.0"
