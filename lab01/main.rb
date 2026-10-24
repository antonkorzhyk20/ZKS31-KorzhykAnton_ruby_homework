# Лабораторна робота 1 — меню для запуску завдань

require_relative "word_stats"
require_relative "guess_number"
require_relative "rock_paper_scissors"

TASKS = {
  "1" => ["Статистика слів", method(:run_word_stats)],
  "2" => ["Вгадай число", method(:play_game)],
  "3" => ["Камінь, ножиці, папір", method(:play_rps)]
}.freeze

loop do
  puts
  puts "Лабораторна робота 1"
  TASKS.each { |key, (title, _)| puts "#{key} - #{title}" }
  puts "0 - Вихід"
  print "> "

  input = gets
  break if input.nil?

  input = input.strip
  break if input == "0"

  task = TASKS[input]
  if task
    puts
    task[1].call
  else
    puts "Невірний вибір, спробуйте ще раз."
  end
end
