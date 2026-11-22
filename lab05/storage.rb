require "json"
require_relative "expense"

module ExpenseTracker
  class Storage
    attr_reader :path

    def initialize(path)
      @path = path
    end

    def load
      return [] unless File.exist?(@path)

      Storage.read(@path)
    end

    # Спершу пишемо в тимчасовий файл, щоб збій посеред запису не зіпсував дані
    def save(expenses)
      temp = "#{@path}.tmp"
      File.write(temp, "#{JSON.pretty_generate(expenses.map(&:to_record))}\n")
      File.rename(temp, @path)
    rescue SystemCallError, IOError, JSON::GeneratorError => e
      remove(temp)
      raise StorageError, "не вдалося зберегти файл #{@path} (#{e.message})."
    end

    def self.read(path)
      text = File.read(path, mode: "r:BOM|UTF-8")
      raise StorageError, "файл #{path} порожній." if text.scrub.strip.empty?

      data = JSON.parse(text)
      raise StorageError, "файл #{path} має містити масив витрат [...]." unless data.is_a?(Array)

      expenses = data.each_with_index.map { |record, index| Expense.from_record(record, index + 1) }
      repeated = expenses.group_by(&:id).find { |_id, same| same.size > 1 }
      raise StorageError, "у файлі #{path} повторюється id #{repeated.first}." if repeated

      expenses
    rescue JSON::ParserError
      raise StorageError, "файл #{path} пошкоджений: це не коректний JSON."
    rescue ValidationError => e
      raise StorageError, "файл #{path} містить некоректні дані: #{e.message}"
    rescue SystemCallError, IOError => e
      raise StorageError, "не вдалося прочитати файл #{path} (#{e.message})."
    end

    private

    def remove(temp)
      File.delete(temp) if File.exist?(temp)
    rescue SystemCallError
      nil
    end
  end
end
