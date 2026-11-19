# Лабораторна робота 5 — Expense Tracker: облік витрат
#
# Запуск: ruby main.rb [файл.json]
# Без аргументу витрати зберігаються в expenses.json поруч із програмою.

require_relative "console"

path = ARGV[0] || File.join(__dir__, "expenses.json")
puts "Файл #{path} ще не існує — починаємо з порожнього списку." unless File.exist?(path)

begin
  tracker = ExpenseTracker::Tracker.new(ExpenseTracker::Storage.new(path))
rescue ExpenseTracker::StorageError => e
  warn "Помилка: #{e.message}"
  warn "Запуск зупинено, файл не змінено. Виправте його або перемістіть і запустіть програму знову."
  exit 1
end

puts "Облік витрат. Файл даних: #{path} (записів: #{tracker.expenses.size})"

begin
  ExpenseTracker::Console.new(tracker).run
rescue Interrupt
  puts
  puts "Роботу перервано. Усі зроблені зміни вже збережено."
end
