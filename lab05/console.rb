# Лабораторна робота 5 — Expense Tracker: консольний інтерфейс

require_relative "tracker"

module ExpenseTracker
  class Console
    MAIN_MENU = {
      "1" => ["Додати витрату", :add_expense],
      "2" => ["Показати всі витрати", :show_all],
      "3" => ["Фільтр за категорією та періодом", :filter_expenses],
      "4" => ["Видалити витрату", :delete_expense],
      "5" => ["Статистика", :statistics],
      "6" => ["Імпорт витрат із JSON-файла", :import_expenses]
    }.freeze

    STATISTICS_MENU = {
      "1" => ["Загальна сума витрат", :show_total],
      "2" => ["Сума за кожною категорією", :show_by_category],
      "3" => ["Найбільша витрата", :show_largest],
      "4" => ["Сума за період", :show_period_total]
    }.freeze

    YES = %w[так т yes y].freeze

    def initialize(tracker, input: $stdin, output: $stdout)
      @tracker = tracker
      @input = input
      @output = output
    end

    def run
      menu("Облік витрат", MAIN_MENU, "Вихід")
      @output.puts "Роботу завершено."
    rescue InputClosed
      @output.puts
      @output.puts "Введення закінчилося — роботу завершено."
    end

    private

    # Показує меню, доки не оберуть 0. Після помилки показує повідомлення
    # і повертає до цього ж меню.
    def menu(title, items, back_label)
      loop do
        @output.puts
        @output.puts title
        items.each { |key, (label, _action)| @output.puts "#{key} - #{label}" }
        @output.puts "0 - #{back_label}"

        choice = ask("> ")
        return if choice == "0"

        item = items[choice]
        if item.nil?
          @output.puts "Невідома команда «#{choice}». Введіть номер пункту меню."
          next
        end

        begin
          send(item.last)
        rescue ValidationError, StorageError => e
          @output.puts "Помилка: #{e.message}"
        end
      end
    end

    def add_expense
      text = ask("Дата (YYYY-MM-DD, Enter — сьогодні): ")
      date = text.empty? ? Date.today : Validation.date(text)
      amount = Validation.parse_amount(ask("Сума в копійках (12550 = 125.50 грн): "))
      category = Validation.category(ask("Категорія (#{CATEGORIES.join(', ')}): ").downcase)
      description = Validation.description(ask("Опис (до #{MAX_DESCRIPTION} символів): "))

      expense = @tracker.add(date: date, amount_in_kopecks: amount, category: category, description: description)
      @output.puts "Витрату додано, id #{expense.id}."
    end

    def show_all
      list = @tracker.expenses
      if list.empty?
        @output.puts "Витрат ще немає. Сума: 0.00 грн"
        return
      end

      print_table(list)
      @output.puts "Усього витрат: #{list.size}, сума: #{ExpenseTracker.hryvnias(@tracker.total(list))} грн"
    end

    def filter_expenses
      text = ask("Категорія (#{CATEGORIES.join(', ')}; Enter — усі): ").downcase
      category = text.empty? ? nil : Validation.category(text)
      from = optional_date("Від дати YYYY-MM-DD (Enter — без обмеження): ")
      to = optional_date("До дати YYYY-MM-DD (Enter — без обмеження): ")

      list = @tracker.filter(category: category, from: from, to: to)
      if list.empty?
        @output.puts "Витрат за цими умовами не знайдено. Сума: 0.00 грн"
        return
      end

      print_table(list)
      @output.puts "Знайдено витрат: #{list.size}, сума: #{ExpenseTracker.hryvnias(@tracker.total(list))} грн"
    end

    def delete_expense
      id = Validation.parse_id(ask("id витрати, яку треба видалити: "))
      expense = @tracker.find(id)
      raise ValidationError, "витрати з id #{id} немає." unless expense

      print_table([expense])
      if YES.include?(ask("Видалити цю витрату? (так/ні): ").downcase)
        @tracker.delete(id)
        @output.puts "Витрату з id #{id} видалено."
      else
        @output.puts "Видалення скасовано."
      end
    end

    def statistics
      menu("Статистика", STATISTICS_MENU, "Назад")
    end

    def show_total
      @output.puts "Загальна сума витрат: #{ExpenseTracker.hryvnias(@tracker.total)} грн " \
                   "(записів: #{@tracker.expenses.size})"
    end

    def show_by_category
      @tracker.totals_by_category.each do |category, sum|
        @output.puts "#{category.ljust(13)}  #{ExpenseTracker.hryvnias(sum).rjust(10)} грн"
      end
    end

    def show_largest
      list = @tracker.largest
      if list.empty?
        @output.puts "Витрат ще немає. Сума: 0.00 грн"
        return
      end

      count = list.size > 1 ? " (таких витрат: #{list.size})" : ""
      @output.puts "Найбільша витрата: #{ExpenseTracker.hryvnias(list.first.amount_in_kopecks)} грн#{count}"
      print_table(list)
    end

    def show_period_total
      from = Validation.date(ask("Від дати (YYYY-MM-DD): "))
      to = Validation.date(ask("До дати (YYYY-MM-DD): "))
      list = @tracker.filter(from: from, to: to)
      if list.empty?
        @output.puts "За період #{from} — #{to} витрат немає. Сума: 0.00 грн"
      else
        @output.puts "Сума за період #{from} — #{to}: #{ExpenseTracker.hryvnias(@tracker.total(list))} грн " \
                     "(витрат: #{list.size})"
      end
    end

    def import_expenses
      # Лапки з'являються, якщо перетягнути файл у вікно консолі
      path = ask("Шлях до JSON-файла: ").delete_prefix('"').delete_suffix('"')
      raise ValidationError, "шлях до файла не може бути порожнім." if path.empty?

      added = @tracker.import(path)
      if added.empty?
        @output.puts "У файлі немає витрат — нічого не імпортовано."
      else
        ids = added.size == 1 ? added.first.id.to_s : "#{added.first.id}–#{added.last.id}"
        @output.puts "Імпортовано витрат: #{added.size}, нові id: #{ids}."
      end
    end

    def optional_date(prompt)
      text = ask(prompt)
      text.empty? ? nil : Validation.date(text)
    end

    # Читає рядок із консолі. Кінець введення — InputClosed.
    def ask(prompt)
      @output.print prompt
      line = @input.gets
      raise InputClosed if line.nil?

      # Переводимо в UTF-8 і прибираємо пошкоджені символи, щоб дивне введення не зламало програму
      line.encode("UTF-8", invalid: :replace, undef: :replace).scrub.strip
    end

    # Таблиця витрат: суми в гривнях із двома цифрами після крапки
    def print_table(list)
      id_width = [list.map { |e| e.id.to_s.length }.max, 2].max
      sum_width = [list.map { |e| ExpenseTracker.hryvnias(e.amount_in_kopecks).length }.max, 9].max

      @output.puts "#{'ID'.rjust(id_width)}  #{'Дата'.ljust(10)}  #{'Категорія'.ljust(13)}  " \
                   "#{'Сума, грн'.rjust(sum_width)}  Опис"
      @output.puts "#{'-' * id_width}  #{'-' * 10}  #{'-' * 13}  #{'-' * sum_width}  #{'-' * 20}"
      list.each do |e|
        @output.puts "#{e.id.to_s.rjust(id_width)}  #{e.date}  #{e.category.ljust(13)}  " \
                     "#{ExpenseTracker.hryvnias(e.amount_in_kopecks).rjust(sum_width)}  #{e.description.gsub(/\s+/, ' ')}"
      end
    end
  end
end
