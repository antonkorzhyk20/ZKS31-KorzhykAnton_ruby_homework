# Лабораторна робота 3 — гра «Судоку»: ігровий процес

require_relative "sudoku"

PROMPT = "Хід (рядок стовпець число), u — скасувати, h — підказка, q — вихід: "

# Одна партія на вибраному рівні
def play_sudoku(level)
  puzzle = level[:puzzle]     # початкові числа, їх змінювати не можна
  solution = level[:solution]
  board = puzzle.map(&:dup)   # поле гравця — копія початкового поля
  history = []                # ходи для скасування: [рядок, стовпець, попереднє число]
  stats = { moves: 0, errors: 0, undos: 0, hints: 0 }

  print_rules(level[:name], board)

  loop do
    puts
    print_board(board)
    print_stats(stats)
    print PROMPT

    input = gets
    command = input.nil? ? "q" : input.scrub.strip.downcase

    case command
    when "q"
      puts "Гру завершено достроково. Правильний розв'язок:"
      print_board(solution)
      print_stats(stats)
      return
    when "u"
      undo_move(board, history, stats)
    when "h"
      show_hint(board, solution, stats)
    else
      error = make_move(board, puzzle, history, command)
      if error
        stats[:errors] += 1
        puts "Помилка: #{error}"
        next
      end

      stats[:moves] += 1
      next unless solved?(board) # перевірка перемоги після кожного ходу

      puts
      print_board(board)
      puts "Вітаємо! Судоку розв'язано правильно!"
      print_stats(stats)
      return
    end
  end
end

def print_rules(name, board)
  size = board.size
  box = block_size(board)
  puts
  puts "Рівень: #{name}"
  puts "Заповніть порожні клітинки (.) числами від 1 до #{size} так, щоб числа"
  puts "не повторювалися в жодному рядку, стовпці та блоці #{box}×#{box}."
  puts "Хід — три числа через пробіл: рядок, стовпець і число, наприклад: 1 2 #{size}."
  puts "Число 0 очищає клітинку. Початкові числа змінювати не можна."
end

def print_stats(stats)
  puts "Ходів: #{stats[:moves]}, помилок: #{stats[:errors]}, " \
       "скасувань: #{stats[:undos]}, підказок: #{stats[:hints]}"
end

# Розбирає введення «рядок стовпець число» і робить хід.
# Повертає текст помилки або nil, якщо хід зроблено.
def make_move(board, puzzle, history, input)
  parts = input.split(/[\s,]+/)
  unless parts.size == 3 && parts.all? { |part| part.match?(/\A\d+\z/) }
    return "некоректне введення. Введіть три числа через пробіл: рядок стовпець число."
  end

  row = parts[0].to_i - 1 # індекси масиву починаються з 0
  col = parts[1].to_i - 1
  value = parts[2].to_i

  error = move_error(board, puzzle, row, col, value)
  return error if error

  history << [row, col, board[row][col]]
  board[row][col] = value
  nil
end

# Скасовує останній хід гравця
def undo_move(board, history, stats)
  if history.empty?
    puts "Немає ходів для скасування."
    return
  end

  row, col, old_value = history.pop
  board[row][col] = old_value
  stats[:undos] += 1
  puts "Хід у клітинці (#{row + 1}, #{col + 1}) скасовано."
end

# Підказка: спершу вказує на число гравця, яке не веде до розв'язку,
# інакше називає правильне число для першої порожньої клітинки
def show_hint(board, solution, stats)
  stats[:hints] += 1
  cells = (0...board.size).to_a.product((0...board.size).to_a)

  wrong = cells.find { |r, c| board[r][c] != EMPTY && board[r][c] != solution[r][c] }
  if wrong
    row, col = wrong
    puts "Підказка: число #{board[row][col]} у клітинці (#{row + 1}, #{col + 1}) не веде до розв'язку."
    return
  end

  row, col = cells.find { |r, c| board[r][c] == EMPTY }
  puts "Підказка: у клітинку (#{row + 1}, #{col + 1}) підходить число #{solution[row][col]}."
end
