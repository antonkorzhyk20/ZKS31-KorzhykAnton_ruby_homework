# Лабораторна робота 4 — «Морський бій»: координати клітинок

require_relative "errors"

module Battleship
  SIZE = 10                                   # поле 10×10
  LETTERS = %w[A B C D E F G H I J].freeze    # назви стовпців

  # Перетворення між текстом гравця («B7») та індексами масиву ([6, 1]: рядок, стовпець)
  module Coordinates
    module_function

    # «B7» → [6, 1]. Для некоректного введення кидає InvalidCoordinateError.
    def parse(text)
      match = text.to_s.scrub.strip.upcase.match(/\A([A-Z])\s*(\d+)\z/)
      raise InvalidCoordinateError, "введіть літеру стовпця і номер рядка, наприклад B7." unless match

      col = LETTERS.index(match[1])
      raise InvalidCoordinateError, "стовпець має бути від A до J." unless col

      row = match[2].to_i - 1
      raise InvalidCoordinateError, "рядок має бути від 1 до #{SIZE}." unless row.between?(0, SIZE - 1)

      [row, col]
    end

    # [6, 1] → «B7»
    def to_text(row, col)
      "#{LETTERS[col]}#{row + 1}"
    end

    # Чи є така клітинка на полі
    def inside?(row, col)
      row.between?(0, SIZE - 1) && col.between?(0, SIZE - 1)
    end
  end
end
