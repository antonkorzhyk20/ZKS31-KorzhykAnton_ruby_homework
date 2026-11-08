# Лабораторна робота 3 — гра «Судоку»: поле і правила
#
# Поле — двовимірний масив чисел N×N, 0 — порожня клітинка.
# Поле 4×4 поділене на блоки 2×2, поле 9×9 — на блоки 3×3.

EMPTY = 0

# Розмір блоку: 2 для поля 4×4, 3 для поля 9×9
def block_size(board)
  Integer.sqrt(board.size)
end

# Шукає таке саме число в рядку, стовпці та блоці клітинки (row, col).
# Повертає, де знайдено повтор (наприклад, «у рядку 2»), або nil.
def conflict(board, row, col, value)
  size = board.size
  box = block_size(board)

  return "у рядку #{row + 1}" if (0...size).any? { |c| c != col && board[row][c] == value }
  return "у стовпці #{col + 1}" if (0...size).any? { |r| r != row && board[r][col] == value }

  top = row - row % box # верхній лівий кут блоку
  left = col - col % box
  (top...top + box).each do |r|
    (left...left + box).each do |c|
      return "у цьому блоці #{box}×#{box}" if [r, c] != [row, col] && board[r][c] == value
    end
  end
  nil
end

# Перевіряє хід: row і col — індекси з 0, value — число (0 — очистити клітинку).
# Повертає текст помилки або nil, якщо хід дозволений.
def move_error(board, puzzle, row, col, value)
  size = board.size
  unless row.between?(0, size - 1) && col.between?(0, size - 1)
    return "рядок і стовпець мають бути від 1 до #{size}."
  end
  return "число має бути від 1 до #{size} (0 — очистити клітинку)." unless value.between?(0, size)

  cell = "(#{row + 1}, #{col + 1})"
  return "у клітинці #{cell} початкове число, змінювати його заборонено." if puzzle[row][col] != EMPTY
  return "клітинка #{cell} вже порожня." if value == EMPTY && board[row][col] == EMPTY
  return "у клітинці #{cell} вже стоїть #{value}." if board[row][col] == value

  place = conflict(board, row, col, value) unless value == EMPTY
  return "число #{value} вже є #{place}." if place

  nil
end

# Перемога: кожен рядок, стовпець і блок містить усі числа від 1 до N
def solved?(board)
  expected = (1..board.size).to_a
  groups = board + board.transpose + blocks(board)
  groups.all? { |group| group.sort == expected }
end

# Усі блоки поля, кожен блок — масив його чисел
def blocks(board)
  box = block_size(board)
  starts = (0...board.size).step(box).to_a
  starts.product(starts).map do |top, left|
    board[top, box].flat_map { |row| row[left, box] }
  end
end

# Виводить поле: зверху номери стовпців, зліва — рядків, '.' — порожня клітинка
def print_board(board)
  box = block_size(board)
  border = "  +" + ("-" * (box * 2 + 1) + "+") * box

  puts "    " + (1..board.size).each_slice(box).map { |cols| cols.join(" ") }.join("   ")
  board.each_with_index do |row, r|
    puts border if (r % box).zero?
    cells = row.map { |value| value == EMPTY ? "." : value.to_s }
    puts "#{r + 1} | " + cells.each_slice(box).map { |part| part.join(" ") }.join(" | ") + " |"
  end
  puts border
end
