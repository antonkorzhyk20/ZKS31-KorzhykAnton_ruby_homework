# Лабораторна робота 2 — «Пиріг із родзинками»
#
# Пиріг — прямокутник із символів '.' (тісто) та 'o' (родзинка).
# Його треба розрізати на n прямокутних шматків однакової площі
# (n — кількість родзинок) так, щоб у кожному шматку була рівно одна родзинка.
# Якщо рішень кілька, обирається те, у якого перший шматок найширший.

RAISIN = "o"

# Перетворює текст пирога на масив рядків.
# Пробіли ігноруються. Велику латинську 'O' та кириличні 'о'/'О' (на вигляд
# такі самі, як 'o') теж вважаємо родзинкою.
def parse_cake(text)
  text.scrub.lines
      .map { |line| line.gsub(/\s+/, "").tr("O\u{43E}\u{41E}", RAISIN * 3) }
      .reject(&:empty?)
end

# Перевіряє пиріг за умовою задачі.
# Повертає текст помилки або nil, якщо пиріг коректний.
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

# Головний метод завдання.
# Приймає пиріг рядком (рядки пирога через "\n") і повертає масив шматків
# (кожен шматок — його рядки через "\n") або [], якщо розрізати неможливо.
def cut(cake)
  grid = parse_cake(cake)
  return [] if cake_error(grid)

  rects = cut_rectangles(grid)
  rects ? rects.map { |rect| piece_text(grid, rect) } : []
end

# Шукає розрізання коректного пирога.
# Повертає масив шматків-прямокутників [верх, ліво, висота, ширина]
# або nil, якщо рішення немає.
def cut_rectangles(grid)
  raisins = grid.join.count(RAISIN)
  area = grid.size * grid.first.size
  return nil unless (area % raisins).zero? # площа не ділиться на n рівних частин

  taken = grid.map { |row| Array.new(row.size, false) } # які клітинки вже вирізано
  rects = []
  place_pieces(grid, taken, area / raisins, rects) ? rects : nil
end

# Пошук із поверненням (backtracking).
# Перша вільна клітинка (зверху вниз, зліва направо) завжди є верхнім лівим
# кутом наступного шматка. Ширину шматка перебираємо від більшої до меншої,
# тому перше знайдене рішення має найширший перший шматок.
def place_pieces(grid, taken, piece_area, rects)
  cell = first_free_cell(taken)
  return true unless cell # вільних клітинок немає — пиріг розрізано

  top, left = cell
  piece_area.downto(1) do |width|
    next unless (piece_area % width).zero?

    rect = [top, left, piece_area / width, width]
    next unless fits?(taken, rect) && raisins_in(grid, rect) == 1

    mark(taken, rect, true)
    rects << rect
    return true if place_pieces(grid, taken, piece_area, rects)

    # Цей шматок не веде до рішення — повертаємо все як було
    rects.pop
    mark(taken, rect, false)
  end
  false
end

# Перша вільна клітинка [рядок, стовпець] або nil, якщо вільних немає
def first_free_cell(taken)
  taken.each_with_index do |row, r|
    c = row.index(false)
    return [r, c] if c
  end
  nil
end

# Чи вміщується шматок у пиріг і чи всі його клітинки ще вільні
def fits?(taken, rect)
  top, left, height, width = rect
  return false if top + height > taken.size || left + width > taken.first.size

  taken[top, height].all? { |row| row[left, width].none? }
end

# Кількість родзинок у шматку
def raisins_in(grid, rect)
  top, left, height, width = rect
  grid[top, height].sum { |row| row[left, width].count(RAISIN) }
end

# Позначає клітинки шматка як вирізані (true) або вільні (false)
def mark(taken, rect, value)
  top, left, height, width = rect
  taken[top, height].each { |row| row.fill(value, left, width) }
end

# Текст шматка: його рядки через "\n"
def piece_text(grid, rect)
  top, left, height, width = rect
  grid[top, height].map { |row| row[left, width] }.join("\n")
end

# Карта розрізання: кожна клітинка позначена номером свого шматка (1–9)
def cut_map(grid, rects)
  map = grid.map { |row| " " * row.size }
  rects.each_with_index do |(top, left, height, width), index|
    map[top, height].each { |row| row[left, width] = (index + 1).to_s * width }
  end
  map
end

# Записує шматки так, як у завданні: кожен з нового рядка, між шматками — кома
def format_pieces(pieces)
  return "[]" if pieces.empty?

  blocks = pieces.map { |piece| piece.lines(chomp: true).map { |line| "  #{line}" }.join("\n") }
  "[\n#{blocks.join("\n,\n")}\n]"
end
