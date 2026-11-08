# Тести для лабораторної роботи 3. Запуск: ruby test_sudoku.rb
# Minitest постачається разом із Ruby. Сама гра не використовує жодних бібліотек.

require "minitest/autorun"
require "rbconfig"
require_relative "puzzles"
require_relative "sudoku"

class SudokuTest < Minitest::Test
  def test_levels_have_correct_and_unique_solutions
    LEVELS.each_value do |level|
      name = level[:name]
      puzzle = level[:puzzle]
      solution = level[:solution]

      assert solved?(solution), "#{name}: розв'язок порушує правила"
      puzzle.each_with_index do |row, r|
        row.each_with_index do |value, c|
          assert_includes [EMPTY, solution[r][c]], value, "#{name}: початкове число не з розв'язку"
        end
      end
      assert_equal 1, count_solutions(puzzle.map(&:dup)), "#{name}: розв'язок має бути єдиним"
    end
  end

  def test_conflicts_in_row_column_and_block
    board = [
      [1, 0, 0, 0],
      [0, 0, 0, 0],
      [0, 0, 0, 0],
      [0, 0, 0, 0]
    ]
    assert_equal "у рядку 1", conflict(board, 0, 3, 1)
    assert_equal "у стовпці 1", conflict(board, 3, 0, 1)
    assert_equal "у цьому блоці 2×2", conflict(board, 1, 1, 1)
    assert_nil conflict(board, 2, 2, 1)
    assert_nil conflict(board, 0, 0, 1) # сама клітинка не вважається повтором
  end

  def test_move_errors
    puzzle = LEVELS["1"][:puzzle]
    board = puzzle.map(&:dup)

    assert_nil move_error(board, puzzle, 0, 0, 4)
    assert_match "від 1 до 4", move_error(board, puzzle, 4, 0, 1)
    assert_match "число має бути", move_error(board, puzzle, 0, 0, 5)
    assert_match "заборонено", move_error(board, puzzle, 0, 1, 4)
    assert_match "вже порожня", move_error(board, puzzle, 0, 0, 0)
    assert_match "вже є у рядку 1", move_error(board, puzzle, 0, 0, 3)
  end

  def test_solved
    solution = LEVELS["1"][:solution]
    assert solved?(solution)
    refute solved?(LEVELS["1"][:puzzle])

    broken = solution.map(&:dup)
    broken[0][0], broken[0][1] = broken[0][1], broken[0][0] # рядок цілий, а стовпці — ні
    refute solved?(broken)
  end

  def test_win_on_every_level
    LEVELS.each do |key, level|
      moves = winning_moves(level)
      output = play(key, *moves, "0")

      assert_includes output, "Вітаємо! Судоку розв'язано правильно!", level[:name]
      assert_includes output, "Ходів: #{moves.size}, помилок: 0", level[:name]
    end
  end

  def test_errors_undo_hints_and_early_exit
    output = play("1", "1 2 4", "abc", "1 1 3", "4 1 4", "h", "u", "u", "h", "q", "0")

    assert_includes output, "Помилка: у клітинці (1, 2) початкове число, змінювати його заборонено."
    assert_includes output, "Помилка: некоректне введення."
    assert_includes output, "Помилка: число 3 вже є у рядку 1."
    assert_includes output, "Підказка: число 4 у клітинці (4, 1) не веде до розв'язку."
    assert_includes output, "Хід у клітинці (4, 1) скасовано."
    assert_includes output, "Немає ходів для скасування."
    assert_includes output, "Підказка: у клітинку (1, 1) підходить число 4."
    assert_includes output, "Гру завершено достроково."
    assert_includes output, "Ходів: 1, помилок: 3, скасувань: 1, підказок: 2"
  end

  private

  # Запускає гру і передає їй команди так, ніби їх вводить гравець
  def play(*commands)
    IO.popen([RbConfig.ruby, File.join(__dir__, "main.rb")], "r+") do |io|
      io.puts(commands)
      io.close_write
      io.read.force_encoding("UTF-8")
    end
  end

  # Ходи, які заповнюють усі порожні клітинки правильними числами
  def winning_moves(level)
    level[:puzzle].each_with_index.flat_map do |row, r|
      row.each_index.select { |c| row[c] == EMPTY }.map { |c| "#{r + 1} #{c + 1} #{level[:solution][r][c]}" }
    end
  end

  # Кількість розв'язків поля: перебір із поверненням
  def count_solutions(board)
    size = board.size
    cell = (0...size).to_a.product((0...size).to_a).find { |r, c| board[r][c] == EMPTY }
    return 1 unless cell # порожніх клітинок немає — знайдено розв'язок

    row, col = cell
    (1..size).sum do |value|
      next 0 if conflict(board, row, col, value)

      board[row][col] = value
      count = count_solutions(board)
      board[row][col] = EMPTY
      count
    end
  end
end
