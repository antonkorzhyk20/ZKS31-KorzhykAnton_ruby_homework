require_relative "storage"

module ExpenseTracker
  class Tracker
    def initialize(storage)
      @storage = storage
      @expenses = storage.load
    end

    def expenses
      @expenses.sort_by { |expense| [expense.date, expense.id] }
    end

    def find(id)
      @expenses.find { |expense| expense.id == id }
    end

    def add(date:, amount_in_kopecks:, category:, description:)
      expense = Expense.new(id: next_id, date: date, amount_in_kopecks: amount_in_kopecks,
                            category: category, description: description)
      change { @expenses << expense }
      expense
    end

    def delete(id)
      expense = find(id)
      raise ValidationError, "витрати з id #{id} немає." unless expense

      change { @expenses.delete(expense) }
      expense
    end

    # Імпортовані записи отримують нові id після найбільшого наявного
    def import(path)
      raise StorageError, "файл #{path} не знайдено." unless File.file?(path)

      imported = Storage.read(path)
      return [] if imported.empty?

      first_id = next_id
      added = imported.each_with_index.map do |expense, index|
        expense.dup.tap { |copy| copy.id = first_id + index }
      end
      change { @expenses.concat(added) }
      added
    end

    def filter(category: nil, from: nil, to: nil)
      raise ValidationError, "початкова дата не може бути пізнішою за кінцеву." if from && to && from > to

      expenses.select do |expense|
        (category.nil? || expense.category == category) &&
          (from.nil? || expense.date >= from) &&
          (to.nil? || expense.date <= to)
      end
    end

    def total(list = @expenses)
      list.sum(&:amount_in_kopecks)
    end

    def totals_by_category
      CATEGORIES.map { |category| [category, total(@expenses.select { |e| e.category == category })] }.to_h
    end

    def largest
      max = @expenses.map(&:amount_in_kopecks).max
      expenses.select { |expense| expense.amount_in_kopecks == max }
    end

    private

    def next_id
      (@expenses.map(&:id).max || 0) + 1
    end

    # Якщо зберегти не вдалося, повертаємо список як був
    def change
      before = @expenses.dup
      yield
      @storage.save(@expenses)
    rescue StorageError => e
      @expenses = before
      raise StorageError, "#{e.message} Зміни скасовано."
    end
  end
end
