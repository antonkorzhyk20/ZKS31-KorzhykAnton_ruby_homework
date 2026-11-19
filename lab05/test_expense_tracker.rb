# Тести для лабораторної роботи 5. Запуск: ruby test_expense_tracker.rb
# Minitest постачається разом із Ruby, встановлювати нічого не потрібно.

require "minitest/autorun"
require "fileutils"
require "stringio"
require "tmpdir"
require "rbconfig"
require_relative "console"

class ExpenseTrackerTest < Minitest::Test
  include ExpenseTracker

  # Сховище, яке не може зберегти файл, — щоб перевірити відкат змін
  class BrokenStorage
    def initialize(expenses)
      @expenses = expenses
    end

    def load
      @expenses
    end

    def save(_expenses)
      raise ExpenseTracker::StorageError, "диск недоступний."
    end
  end

  def setup
    @dir = Dir.mktmpdir
    @path = File.join(@dir, "expenses.json")
  end

  def teardown
    FileUtils.remove_entry(@dir)
  end

  # --- правила для полів ---

  def test_dates
    assert_equal Date.new(2024, 2, 29), Validation.date("2024-02-29") # високосний рік
    ["2026-02-29", "2026-13-01", "2026-04-31", "0000-01-01"].each do |text|
      assert_raises(ValidationError, text) { Validation.date(text) }
    end
    ["2026-1-5", "05.11.2026", "2026/11/05", " 2026-11-05", "", nil, 20_261_105].each do |value|
      assert_raises(ValidationError, value.inspect) { Validation.date(value) }
    end
  end

  def test_amounts_and_ids
    assert_equal 12_550, Validation.amount(12_550)
    [0, -5, 12.5, "100", nil, true].each do |value|
      assert_raises(ValidationError, value.inspect) { Validation.amount(value) }
    end
    assert_equal 7, Validation.parse_id("7")
    ["0", "-1", "1.5", "abc", ""].each do |text|
      assert_raises(ValidationError, text.inspect) { Validation.parse_amount(text) }
    end
  end

  def test_categories_and_descriptions
    assert_equal "study", Validation.category("study")
    assert_raises(ValidationError) { Validation.category("Food") }
    assert_equal "Обід", Validation.description("   Обід  ")
    assert_equal "я" * 200, Validation.description("я" * 200)
    ["", "    ", "я" * 201, nil, 5].each do |value|
      assert_raises(ValidationError, value.inspect) { Validation.description(value) }
    end
  end

  def test_hryvnias
    assert_equal "125.50", ExpenseTracker.hryvnias(12_550)
    assert_equal "0.05", ExpenseTracker.hryvnias(5)
    assert_equal "1.00", ExpenseTracker.hryvnias(100)
  end

  # --- файл даних ---

  def test_missing_file_and_empty_list
    assert_equal [], Storage.new(@path).load
    File.write(@path, "[]")
    assert_equal [], Storage.new(@path).load
  end

  def test_bad_files_stop_loading_and_stay_unchanged
    bad = {
      "порожній" => "",
      "пошкоджений" => '[{"id": 1,',
      "некоректні дані" => record_json("date" => "2026-02-30"),
      "повторюється id" => "[#{record_json[1..-2]}, #{record_json[1..-2]}]"
    }
    bad.each do |expected, content|
      File.write(@path, content)
      error = assert_raises(StorageError) { Storage.new(@path).load }
      assert_includes error.message, expected
      assert_equal content, read_data
    end
  end

  def test_saved_expenses_are_restored_after_restart
    tracker = Tracker.new(Storage.new(@path))
    tracker.add(date: Date.new(2026, 11, 1), amount_in_kopecks: 12_550, category: "food", description: "Обід")

    again = Tracker.new(Storage.new(@path))
    assert_equal ["Обід"], again.expenses.map(&:description)
    assert_equal 12_550, JSON.parse(read_data).first["amount_in_kopecks"]
  end

  # --- дії з витратами ---

  def test_ids_sorting_and_delete
    tracker = Tracker.new(Storage.new(@path))
    add(tracker, "2026-11-05", 100)
    add(tracker, "2026-11-01", 200)
    add(tracker, "2026-11-05", 300)

    assert_equal [2, 1, 3], tracker.expenses.map(&:id) # за датою, потім за id
    tracker.delete(1)
    assert_equal [2, 3], tracker.expenses.map(&:id)
    assert_equal 4, add(tracker, "2026-11-06", 400).id
    assert_raises(ValidationError) { tracker.delete(99) }
  end

  def test_filter_and_statistics
    tracker = Tracker.new(Storage.new(@path))
    add(tracker, "2026-11-01", 5000, "food")
    add(tracker, "2026-11-10", 9000, "study")
    add(tracker, "2026-11-20", 9000, "food")

    assert_equal [1, 3], tracker.filter(category: "food").map(&:id)
    assert_equal [1, 2], tracker.filter(from: Date.new(2026, 11, 1), to: Date.new(2026, 11, 10)).map(&:id)
    assert_equal [], tracker.filter(from: Date.new(2026, 12, 1))
    assert_raises(ValidationError) { tracker.filter(from: Date.new(2026, 11, 2), to: Date.new(2026, 11, 1)) }

    assert_equal 23_000, tracker.total
    assert_equal({ "food" => 14_000, "transport" => 0, "study" => 9000, "entertainment" => 0, "other" => 0 },
                 tracker.totals_by_category)
    assert_equal [2, 3], tracker.largest.map(&:id) # дві витрати з однаковою найбільшою сумою
  end

  def test_import_gives_new_ids
    tracker = Tracker.new(Storage.new(@path))
    add(tracker, "2026-11-01", 100)
    add(tracker, "2026-11-02", 200)

    added = tracker.import(File.join(__dir__, "sample_import.json")) # у файлі id 1, 2, 3
    assert_equal [3, 4, 5], added.map(&:id)
    assert_equal 6, add(tracker, "2026-11-30", 50).id
    assert_equal 6, Tracker.new(Storage.new(@path)).expenses.size
  end

  def test_bad_import_changes_nothing
    tracker = Tracker.new(Storage.new(@path))
    add(tracker, "2026-11-01", 100)
    saved = read_data

    error = assert_raises(StorageError) { tracker.import(File.join(__dir__, "sample_import_invalid.json")) }
    assert_includes error.message, "запис №2"
    assert_raises(StorageError) { tracker.import(File.join(@dir, "missing.json")) }
    assert_equal 1, tracker.expenses.size
    assert_equal saved, read_data
  end

  def test_failed_save_rolls_back
    old = Expense.new(id: 1, date: Date.new(2026, 11, 1), amount_in_kopecks: 100, category: "food", description: "Чай")
    tracker = Tracker.new(BrokenStorage.new([old]))

    assert_raises(StorageError) { add(tracker, "2026-11-02", 200) }
    assert_raises(StorageError) { tracker.delete(1) }
    assert_raises(StorageError) { tracker.import(File.join(__dir__, "sample_import.json")) }
    assert_equal [old], tracker.expenses
  end

  # --- консоль ---

  def test_console_session
    output = run_console("7",                                            # невідома команда
                         "1", "2026-11-01", "12550", "Food", " Обід ",   # додати
                         "1", "2026-02-30",                              # неіснуюча дата
                         "1", "2026-11-02", "12.50",                     # сума не в копійках
                         "4", "1", "ні",                                 # видалення скасовано
                         "5", "9", "4", "2026-11-05", "2026-11-01", "1", "0", # статистика
                         "2", "0")

    assert_includes output, "Невідома команда «7»"
    assert_includes output, "Витрату додано, id 1."
    assert_includes output, "Помилка: дати 2026-02-30 не існує в календарі."
    assert_includes output, "Помилка: сума має бути додатним цілим числом копійок"
    assert_includes output, "Видалення скасовано."
    assert_includes output, "Невідома команда «9»"
    assert_includes output, "Помилка: початкова дата не може бути пізнішою за кінцеву."
    assert_includes output, "Загальна сума витрат: 125.50 грн (записів: 1)"
    assert_includes output, " 1  2026-11-01  food              125.50  Обід"
    assert_includes output, "Роботу завершено."
  end

  def test_console_delete_and_end_of_input
    output = run_console("1", "2026-11-01", "500", "other", "Ручка", "4", "1", "так", "2")
    assert_includes output, "Витрату з id 1 видалено."
    assert_includes output, "Витрат ще немає. Сума: 0.00 грн"
    assert_includes output, "Введення закінчилося — роботу завершено."
  end

  def test_program_refuses_broken_file
    File.write(@path, "{пошкоджено")
    output, status = run_main
    refute status.success?
    assert_includes output, "пошкоджений"
    assert_equal "{пошкоджено", read_data
  end

  def test_program_starts_with_missing_file
    output, status = run_main("2", "0")
    assert status.success?
    assert_includes output, "починаємо з порожнього списку"
    refute File.exist?(@path) # без змін файл не створюється
  end

  private

  # Вміст файла даних як UTF-8 (незалежно від налаштувань системи)
  def read_data
    File.read(@path, encoding: "UTF-8")
  end

  def add(tracker, date, amount, category = "other")
    tracker.add(date: Date.parse(date), amount_in_kopecks: amount, category: category, description: "Тест")
  end

  def record_json(changes = {})
    record = { "id" => 1, "date" => "2026-11-01", "amount_in_kopecks" => 100,
               "category" => "food", "description" => "Чай" }.merge(changes)
    JSON.generate([record])
  end

  def run_console(*lines)
    output = StringIO.new
    tracker = Tracker.new(Storage.new(@path))
    Console.new(tracker, input: StringIO.new(lines.map { |line| "#{line}\n" }.join), output: output).run
    output.string
  end

  def run_main(*lines)
    output = IO.popen([RbConfig.ruby, File.join(__dir__, "main.rb"), @path], "r+", err: %i[child out]) do |io|
      io.puts(lines)
      io.close_write
      io.read.force_encoding("UTF-8")
    end
    [output, Process.last_status]
  end
end
