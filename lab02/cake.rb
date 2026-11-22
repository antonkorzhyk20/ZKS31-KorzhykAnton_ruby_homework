RAISIN = "o"

# Велику O та кириличні о/О теж вважаємо родзинкою: на вигляд вони однакові
def parse_cake(text)
  text.scrub.lines
      .map { |line| line.gsub(/\s+/, "").tr("O\u{43E}\u{41E}", RAISIN * 3) }
      .reject(&:empty?)
end

def cake_error(grid)
  return "Пиріг порожній." if grid.empty?
  return "Усі рядки пирога мають бути однакової довжини." if grid.map(&:size).uniq.size > 1

  wrong = grid.join.delete(".#{RAISIN}")
  unless wrong.empty?
    return "Недопустимі символи: #{wrong.chars.uniq.join(' ')}. Дозволені лише '.' та '#{RAISIN}'."
  end

  raisins = grid.join.count(RAISIN)
  return "Родзинок має бути від 2 до 9, а в цьому пирозі — #{raisins}." unless raisins.between?(2, 9)

  nil
end

def cut(cake)
  grid = parse_cake(cake)
  return [] if cake_error(grid)

  rects = cut_rectangles(grid)
  rects ? rects.map { |rect| piece_text(grid, rect) } : []
end

# Шматок — прямокутник [верх, ліво, висота, ширина]
def cut_rectangles(grid)
  raisins = grid.join.count(RAISIN)
  area = grid.size * grid.first.size
  return nil unless (area % raisins).zero?

  taken = grid.map { |row| Array.new(row.size, false) }
  rects = []
  place_pieces(grid, taken, area / raisins, rects) ? rects : nil
end

# Перша вільна клітинка завжди є верхнім лівим кутом наступного шматка.
# Ширини перебираємо від більшої до меншої, тому перше знайдене рішення
# має найширший перший шматок.
def place_pieces(grid, taken, piece_area, rects)
  cell = first_free_cell(taken)
  return true unless cell

  top, left = cell
  piece_area.downto(1) do |width|
    next unless (piece_area % width).zero?

    rect = [top, left, piece_area / width, width]
    next unless fits?(taken, rect) && raisins_in(grid, rect) == 1

    mark(taken, rect, true)
    rects << rect
    return true if place_pieces(grid, taken, piece_area, rects)

    rects.pop
    mark(taken, rect, false)
  end
  false
end

def first_free_cell(taken)
  taken.each_with_index do |row, r|
    c = row.index(false)
    return [r, c] if c
  end
  nil
end

def fits?(taken, rect)
  top, left, height, width = rect
  return false if top + height > taken.size || left + width > taken.first.size

  taken[top, height].all? { |row| row[left, width].none? }
end

def raisins_in(grid, rect)
  top, left, height, width = rect
  grid[top, height].sum { |row| row[left, width].count(RAISIN) }
end

def mark(taken, rect, value)
  top, left, height, width = rect
  taken[top, height].each { |row| row.fill(value, left, width) }
end

def piece_text(grid, rect)
  top, left, height, width = rect
  grid[top, height].map { |row| row[left, width] }.join("\n")
end

def cut_map(grid, rects)
  map = grid.map { |row| " " * row.size }
  rects.each_with_index do |(top, left, height, width), index|
    map[top, height].each { |row| row[left, width] = (index + 1).to_s * width }
  end
  map
end

def format_pieces(pieces)
  return "[]" if pieces.empty?

  blocks = pieces.map { |piece| piece.lines(chomp: true).map { |line| "  #{line}" }.join("\n") }
  "[\n#{blocks.join("\n,\n")}\n]"
end
