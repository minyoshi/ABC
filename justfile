set shell := ["bash", "-euo", "pipefail", "-c"]

# デフォルトはヘルプ(レシピ一覧)を表示
default: help

# ヘルプを表示
help:
    @just --list --unsorted

# AC後の掃除: ビルド成果物を削除し、abc.cpp を restore する
[confirm(".out / *.dSYM を削除し、abc.cpp を restore しますか?")]
clean:
    @find . -type f -name '*.out' -delete
    @find . -type d -name '*.dSYM' -prune -exec rm -rf {} \;
    @git restore abc.cpp

# テスト実施
test:
    @bash ./test/test.sh
