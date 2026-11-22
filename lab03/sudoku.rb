EMPTY = 0

def block_size(board)
  Integer.sqrt(board.size)
end

# Повертає, де вже є таке число (наприклад, «у рядку 2»), або nil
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

# row і col — індекси з 0, value 0 очищає клітинку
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

def solved?(board)
  expected = (1..board.size).to_a
  groups = board + board.transpose + blocks(board)
  groups.all? { |group| group.sort == expected }
end

def blocks(board)
  box = block_size(board)
  starts = (0...board.size).step(box).to_a
  starts.product(starts).map do |top, left|
    board[top, box].flat_map { |row| row[left, box] }
  end
end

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
