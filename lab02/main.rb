# Лабораторна робота 2 — «Пиріг із родзинками»: консольне меню

require_relative "cake"

# Приклади із завдання
EXAMPLES = [
  "........\n..o.....\n...o....\n........",
  ".o......\n......o.\n....o...\n..o.....",
  ".o.o....\n........\n....o...\n........\n.....o..\n........"
].freeze

# Зчитує пиріг із консолі до порожнього рядка (або до кінця введення)
def read_cake
  puts "Введіть пиріг по рядках: '.' — тісто, '#{RAISIN}' — родзинка."
  puts "Щоб закінчити, введіть порожній рядок."

  lines = []
  while (line = gets)
    line = line.scrub.strip
    break if line.empty? && !lines.empty?

    lines << line unless line.empty?
  end
  lines.join("\n")
end

# Розрізає пиріг і виводить результат
def show_cut(text)
  grid = parse_cake(text)
  error = cake_error(grid)
  if error
    puts "Помилка: #{error}"
    return
  end

  raisins = grid.join.count(RAISIN)
  puts "Пиріг: ширина #{grid.first.size}, висота #{grid.size}, родзинок #{raisins}."

  rects = cut_rectangles(grid)
  unless rects
    puts "Розрізати пиріг на однакові прямокутні шматки з однією родзинкою в кожному неможливо."
    puts "Результат: []"
    return
  end

  pieces = rects.map { |rect| piece_text(grid, rect) }
  puts "Площа кожного шматка: #{grid.size * grid.first.size / raisins}. Результат:"
  puts format_pieces(pieces)
  puts
  puts "Карта розрізання (цифра — номер шматка):"
  cut_map(grid, rects).each { |row| puts "  #{row}" }
  puts
  puts "Масив Ruby: #{pieces.inspect}"
end

loop do
  puts
  puts "Лабораторна робота 2 — «Пиріг із родзинками»"
  puts "1 - Розрізати свій пиріг"
  puts "2 - Приклади із завдання"
  puts "0 - Вихід"
  print "> "

  input = gets
  break if input.nil?

  case input.scrub.strip
  when "1"
    puts
    show_cut(read_cake)
  when "2"
    EXAMPLES.each_with_index do |cake, index|
      puts
      puts "Приклад #{index + 1}:"
      cake.each_line { |row| puts "  #{row.chomp}" }
      show_cut(cake)
    end
  when "0"
    break
  else
    puts "Невірний вибір, спробуйте ще раз."
  end
end
