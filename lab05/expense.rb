# Лабораторна робота 5 — Expense Tracker: витрата і правила для її полів

require "date"
require_relative "errors"

module ExpenseTracker
  CATEGORIES = %w[food transport study entertainment other].freeze
  MAX_DESCRIPTION = 200
  FIELDS = %w[id date amount_in_kopecks category description].freeze

  # 12550 копійок → "125.50"
  def self.hryvnias(kopecks)
    format("%d.%02d", kopecks / 100, kopecks % 100)
  end

  # Правила для полів витрати. Кожен метод повертає правильне значення
  # або кидає ValidationError із поясненням, що не так.
  module Validation
    module_function

    def id(value)
      return value if value.is_a?(Integer) && value.positive?

      raise ValidationError, "id має бути додатним цілим числом."
    end

    def amount(value)
      return value if value.is_a?(Integer) && value.positive?

      raise ValidationError, "сума має бути додатним цілим числом копійок, наприклад 12550 (= 125.50 грн)."
    end

    # Рядок «YYYY-MM-DD» → Date. Дата має існувати в календарі (2026-02-30 — ні).
    def date(value)
      match = value.is_a?(String) && value.match(/\A(\d{4})-(\d{2})-(\d{2})\z/)
      raise ValidationError, "дата має бути у форматі YYYY-MM-DD, наприклад 2026-11-19." unless match

      year, month, day = match.captures.map(&:to_i)
      unless year.positive? && Date.valid_date?(year, month, day)
        raise ValidationError, "дати #{value} не існує в календарі."
      end

      Date.new(year, month, day)
    end

    def category(value)
      return value if CATEGORIES.include?(value)

      raise ValidationError, "категорія має бути однією з: #{CATEGORIES.join(', ')}."
    end

    # Опис без крайніх пробілів: непорожній і не довший за MAX_DESCRIPTION символів
    def description(value)
      raise ValidationError, "опис має бути текстом." unless value.is_a?(String)

      text = value.strip
      raise ValidationError, "опис не може бути порожнім." if text.empty?
      if text.length > MAX_DESCRIPTION
        raise ValidationError, "опис має бути не довшим за #{MAX_DESCRIPTION} символів (зараз #{text.length})."
      end

      text
    end

    # Число з консолі: у рядку мають бути лише цифри
    def parse_id(text)
      id(text.match?(/\A\d+\z/) ? text.to_i : nil)
    end

    def parse_amount(text)
      amount(text.match?(/\A\d+\z/) ? text.to_i : nil)
    end
  end

  # Одна витрата: дата зберігається як Date, сума — у копійках
  Expense = Struct.new(:id, :date, :amount_in_kopecks, :category, :description, keyword_init: true) do
    # Створює витрату із запису JSON-файла, перевіривши всі поля.
    # number — номер запису у файлі, щоб повідомлення про помилку було зрозумілим.
    def self.from_record(record, number)
      raise ValidationError, "запис має бути об'єктом JSON {...}." unless record.is_a?(Hash)

      missing = FIELDS - record.keys
      raise ValidationError, "немає поля #{missing.first}." unless missing.empty?

      extra = record.keys - FIELDS
      raise ValidationError, "зайве поле #{extra.first}." unless extra.empty?

      new(id: Validation.id(record["id"]),
          date: Validation.date(record["date"]),
          amount_in_kopecks: Validation.amount(record["amount_in_kopecks"]),
          category: Validation.category(record["category"]),
          description: Validation.description(record["description"]))
    rescue ValidationError => e
      raise ValidationError, "запис №#{number}: #{e.message}"
    end

    # Запис для JSON-файла
    def to_record
      { "id" => id, "date" => date.iso8601, "amount_in_kopecks" => amount_in_kopecks,
        "category" => category, "description" => description }
    end
  end
end
