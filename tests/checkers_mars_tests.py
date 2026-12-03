import argparse
import re
import subprocess
import sys
import tempfile
from pathlib import Path


PROJECT_ROOT = Path(__file__).resolve().parents[1]
ASSEMBLY_PATH = PROJECT_ROOT / "checkers.asm"


def load_mars_jar_from_env() -> Path:
    env_path = PROJECT_ROOT / ".env"
    if not env_path.is_file():
        raise ValueError(f"Configuration file not found: {env_path}")

    for line in env_path.read_text(encoding="utf-8").splitlines():
        line = line.strip()
        if not line or line.startswith("#"):
            continue

        key, separator, value = line.partition("=")
        if separator and key.strip() == "MARS_JAR":
            value = value.strip()
            if len(value) >= 2 and value[0] == value[-1] and value[0] in "\"'":
                value = value[1:-1]
            if not value:
                raise ValueError("MARS_JAR is empty in .env")
            return Path(value)
    raise ValueError(f"MARS_JAR is not set in {env_path}")


def run_mars(
    input_text: str, mars_jar: Path, assembly_path: Path = ASSEMBLY_PATH
) -> str:
    result = subprocess.run(
        ["java", "-jar", str(mars_jar), "nc", "se1", str(assembly_path)],
        input=input_text,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
        check=False,
        timeout=60,
    )
    output = result.stdout + result.stderr
    if result.returncode:
        raise AssertionError(f"MARS exited with {result.returncode}:\n{output}")
    return output






# Bàn cờ được in dạng lưới, mỗi ô tối có ký hiệu quân và số ô, ví dụ hàng 1:
#   |      | r  1 |      | r  2 |      | r  3 |      | r  4 |
# Hàm này trả về các bàn cờ đã in, mỗi bàn là 8 chuỗi, mỗi chuỗi là 4 ô tối
# của một hàng theo thứ tự in ('.' là ô trống), ví dụ hàng 1 là "rrrr".
def printed_boards(output: str) -> list[list[str]]:
    boards: list[list[str]] = []
    rows: list[str] = []
    for line in output.splitlines():
        if line.startswith("|"):
            rows.append("".join(re.findall(r"([.rbRB]) +\d+", line)))
            if len(rows) == 8:
                boards.append(rows)
                rows = []
    assert boards and not rows, f"Board rows are incomplete:\n{output}"
    return boards


# Commit này code gì: Khởi tạo bàn cờ 8x8, đặt Tốt Đỏ ở ba hàng trên và Tốt
# Đen ở ba hàng dưới, sau đó in trạng thái bàn cờ.
# Input: Không nhập gì; chỉ chạy chương trình.
# Output mong đợi (4 ô tối mỗi hàng, từ hàng 1 đến 8):
#   rrrr rrrr rrrr .... .... bbbb bbbb bbbb
# Test kiểm tra có đúng 8 hàng và quân Đen/Đỏ nằm đúng ba hàng ban đầu.
def test_initial_board(mars_jar: Path) -> None:
    output = run_mars("", mars_jar)
    boards = printed_boards(output)
    assert len(boards) == 1, f"Expected 1 board, got {len(boards)}"
    assert boards[0] == ["rrrr"] * 3 + ["...."] * 2 + ["bbbb"] * 3
    assert "| r  1 |" in output and "| b 32 |" in output
















































def main() -> int:
    parser = argparse.ArgumentParser(description="Run checkers MARS integration tests.")
    parser.add_argument(
        "--mars-jar",
        type=Path,
        help="path to MARS jar (overrides MARS_JAR in .env)",
    )
    args = parser.parse_args()

    try:
        mars_jar = args.mars_jar or load_mars_jar_from_env()
    except ValueError as error:
        parser.error(str(error))
    if not mars_jar.is_file():
        parser.error(f"MARS jar not found: {mars_jar}")
    if not ASSEMBLY_PATH.is_file():
        parser.error(f"MIPS assembly file not found: {ASSEMBLY_PATH}")

    tests = (
        test_initial_board,
    )
    try:
        for test in tests:
            test(mars_jar)
            print(f"PASS: {test.__name__}")
    except (AssertionError, OSError, RuntimeError, subprocess.TimeoutExpired) as error:
        print(f"FAIL: {error}", file=sys.stderr)
        return 1

    print(f"All {len(tests)} MARS integration tests passed.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
