# Лабораторна робота 3 — гра «Судоку»: вибір рівня

require_relative "puzzles"
require_relative "game"

begin
  loop do
    puts
    puts "Гра «Судоку»"
    LEVELS.each { |key, level| puts "#{key} - #{level[:name]}" }
    puts "0 - Вихід"
    print "> "

    input = gets
    break if input.nil?

    input = input.scrub.strip
    break if input == "0"

    level = LEVELS[input]
    if level
      play_sudoku(level)
    else
      puts "Невірний вибір, спробуйте ще раз."
    end
  end
rescue Interrupt
  puts
  puts "Гру перервано."
end
