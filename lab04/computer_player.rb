# Лабораторна робота 4 — «Морський бій»: комп'ютерний суперник

require_relative "coordinates"

module Battleship
  # Комп'ютер стріляє лише в ще не відкриті клітинки, тому ніколи не повторює постріл.
  # Після влучання він добиває корабель: стріляє в сусідні клітинки, а коли влучань
  # два і більше — продовжує вздовж лінії корабля.
  class ComputerPlayer
    def initialize(random = Random.new)
      @random = random
      @wounded = [] # влучання в корабель, який ще не знищено
    end

    # Обирає клітинку для пострілу по полю board
    def choose_target(board)
      candidates = finishing_shots(board)
      candidates = board.closed_cells if candidates.empty?
      candidates.sample(random: @random)
    end

    # Запам'ятовує результат пострілу в клітинку cell
    def remember(cell, result)
      case result
      when :hit then @wounded << cell
      when :sunk then @wounded.clear
      end
    end

    private

    # Клітинки, куди варто стріляти, щоб добити поранений корабель
    def finishing_shots(board)
      return [] if @wounded.empty?

      rows = @wounded.map(&:first)
      cols = @wounded.map(&:last)
      cells =
        if @wounded.size == 1
          row, col = @wounded.first
          [[row - 1, col], [row + 1, col], [row, col - 1], [row, col + 1]]
        elsif rows.uniq.size == 1 # корабель лежить горизонтально
          [[rows.first, cols.min - 1], [rows.first, cols.max + 1]]
        else # вертикально
          [[rows.min - 1, cols.first], [rows.max + 1, cols.first]]
        end
      cells.select { |row, col| Coordinates.inside?(row, col) && !board.opened?(row, col) }
    end
  end
end
