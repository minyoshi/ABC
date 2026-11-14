#!/bin/bash
# ストレステスト: gen(入力生成) → naive(正解) と main(提出解) の出力を比較し、
# 差異が出るか、いずれかのプログラムが異常終了するまで繰り返す。

set -u

# ---------- パス ----------
readonly PROJECT_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
readonly TEST_DIR="$PROJECT_ROOT/test"
readonly CASE_DIR="$TEST_DIR/testcases"
readonly TMP_DIR="$TEST_DIR/tmp"

readonly INPUT="$CASE_DIR/input.txt"
readonly EXPECTED="$CASE_DIR/expected.txt"
readonly ACTUAL="$CASE_DIR/actual.txt"

readonly GEN_BIN="$TMP_DIR/gen.out"
readonly NAIVE_BIN="$TMP_DIR/naive.out"
readonly MAIN_BIN="$TMP_DIR/main.out"

# ---------- 表示設定 ----------
readonly GREEN='\033[32m'
readonly RED='\033[31m'
readonly CYAN='\033[36m'
readonly RESET='\033[0m'
readonly BOLD='\033[1m'

readonly SPINNER=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
readonly BAR_WIDTH=20
readonly PROGRESS_INTERVAL=5   # 何ケースごとに表示を更新するか
readonly BAR_STEP=50           # 何ケースでバーが1マス進むか

# ---------- 状態 ----------
count=0
spinner_index=0
fail_reason=""                 # 異常終了時の理由

# ---------- 関数 ----------
compile() {
    local src=$1 out=$2
    if ! g++ -std=c++20 -O3 "$src" -o "$out"; then
        echo "コンパイルに失敗しました: $src" >&2
        exit 1
    fi
}

clear_line() {
    printf '\r\033[K'
}

# $1: 塗りつぶすマス数
make_bar() {
    local filled=$1 bar="" i
    for ((i = 0; i < BAR_WIDTH; i++)); do
        if ((i < filled)); then
            bar+="█"
        else
            bar+="░"
        fi
    done
    printf '%s' "$bar"
}

show_progress() {
    local spinner="${SPINNER[spinner_index]}"
    spinner_index=$(((spinner_index + 1) % ${#SPINNER[@]}))

    local bar
    bar=$(make_bar $(((count / BAR_STEP) % (BAR_WIDTH + 1))))

    clear_line
    printf "${CYAN}${BOLD}%s Stress Test${RESET}  ${GREEN}%s${RESET}  %'d tests  │  %ds" \
        "$spinner" "$bar" "$count" "$SECONDS"
}

print_input() {
    echo "--- input ---"
    cat "$INPUT"
}

report_failure() {
    clear_line
    printf "${RED}${BOLD}✗ WA${RESET}  %'d tests  │  %ds\n" "$count" "$SECONDS"

    print_input
    echo "--- expected ---"
    cat "$EXPECTED"
    echo "--- actual ---"
    cat "$ACTUAL"
}

report_abnormal_exit() {
    clear_line
    printf "${RED}${BOLD}✗ RE${RESET}  %'d tests  │  %ds\n" "$count" "$SECONDS"
    echo "$fail_reason"

    print_input
}

handle_interrupt() {
    clear_line
    printf "${RED}${BOLD}✗ 中断${RESET}  %'d tests  │  %ds\n" "$count" "$SECONDS"
    exit 130
}

# $1: 表示名, $2以降: 実行するコマンド
# 終了コードが 0 以外なら fail_reason を設定して 1 を返す。
# (リダイレクトは呼び出し側で指定したものがそのまま引き継がれる)
run_step() {
    local name=$1
    shift
    "$@"
    local rc=$?
    if ((rc != 0)); then
        if ((rc > 128)); then
            fail_reason="$name が異常終了しました (exit code $rc / signal $((rc - 128)))"
        else
            fail_reason="$name が異常終了しました (exit code $rc)"
        fi
        return 1
    fi
    return 0
}

run_one_case() {
    run_step gen   "$GEN_BIN"                  >"$INPUT"    || return 1
    run_step naive "$NAIVE_BIN" <"$INPUT"      >"$EXPECTED" || return 1
    run_step main  "$MAIN_BIN"  <"$INPUT"      >"$ACTUAL"   || return 1
}

# ---------- メイン ----------
main() {
    mkdir -p "$CASE_DIR" "$TMP_DIR"

    compile "$TEST_DIR/gen.cpp"   "$GEN_BIN"
    compile "$TEST_DIR/naive.cpp" "$NAIVE_BIN"
    compile "$PROJECT_ROOT/abc.cpp" "$MAIN_BIN"

    trap handle_interrupt SIGINT
    SECONDS=0

    local status=0
    while true; do
        if ! run_one_case; then
            report_abnormal_exit
            status=1
            break
        fi
        count=$((count + 1))

        if ! diff -q "$EXPECTED" "$ACTUAL" >/dev/null; then
            report_failure
            status=1
            break
        fi

        if ((count % PROGRESS_INTERVAL == 0)); then
            show_progress
        fi
    done

    echo
    return "$status"
}

main "$@"