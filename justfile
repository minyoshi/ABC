set shell := ["bash", "-euo", "pipefail", "-c"]

# デフォルトはヘルプ(レシピ一覧)を表示
default: help

# ヘルプを表示
help:
    @just --list --unsorted

# プロジェクト配下の .out / .dSYM を削除
clean:
    @find . -type f -name '*.out' -delete
    @find . -type d -name '*.dSYM' -prune -exec rm -rf {} \;

# テスト実施
test:
    @bash ./test/test.sh
