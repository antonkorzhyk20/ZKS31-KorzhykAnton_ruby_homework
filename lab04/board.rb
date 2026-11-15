# Лабораторна робота 4 — «Морський бій»: ігрове поле

require_relative "errors"
require_relative "coordinates"
require_relative "ship"

module Battleship
  # Поле 10×10: де стоять кораблі і які клітинки вже відкриті пострілами
  class Board
    FLEET = [4, 3, 3, 2, 2, 2, 1, 1, 1, 1].freeze # 1 корабель на 4 клітинки, 2 — на 3, 3 — на 2, 4 — на 1
    PLACEMENT_ATTEMPTS = 100

    # Позначення клітинок на екрані
    UNKNOWN = "." # у клітинку ще не стріляли
    SHIP = "#"    # корабель (видно лише на своєму полі)
    HIT = "X"     # влучання
    MISS = "*"    # промах або клітинка біля знищеного корабля

    attr_reader :ships

    def initialize
      @grid = Array.new(SIZE) { Array.new(SIZE) }           # корабель у клітинці або nil
      @opened = Array.new(SIZE) { Array.new(SIZE, false) }  # чи відкрита клітинка
      @ships = []
    end

    # Автоматично розставляє весь флот у випадкових місцях
    def place_fleet(random = Random.new)
      attempts = 0
      begin
        attempts += 1
        remove_ships
        FLEET.each { |size| add_ship(random_position(size, random)) }
      rescue PlacementError
        retry if attempts < PLACEMENT_ATTEMPTS # кораблі «застрягли» — починаємо спочатку

        raise
      end
    end

    # Ставить корабель на клітинки cells, якщо це дозволяють правила
    def add_ship(cells)
      raise PlacementError, "корабель не можна поставити на #{cells.inspect}." unless can_place?(cells)

      ship = Ship.new(cells)
      cells.each { |row, col| @grid[row][col] = ship }
      @ships << ship
      ship
    end

    # Кораблі не можуть перетинатися або торкатися, зокрема по діагоналі:
    # кожна клітинка корабля і всі її сусіди мають бути вільними
    def can_place?(cells)
      cells.all? do |row, col|
        Coordinates.inside?(row, col) && area_around(row, col).none? { |r, c| @grid[r][c] }
      end
    end

    # Постріл у клітинку. Повертає :miss, :hit або :sunk (корабель знищено).
    def fire(row, col)
      raise InvalidCoordinateError, "такої клітинки немає на полі." unless Coordinates.inside?(row, col)
      if @opened[row][col]
        raise AlreadyShotError, "клітинка #{Coordinates.to_text(row, col)} вже відкрита, оберіть іншу."
      end

      @opened[row][col] = true
      ship = @grid[row][col]
      return :miss unless ship

      ship.hit
      return :hit unless ship.sunk?

      # Навколо знищеного корабля інших кораблів бути не може — відкриваємо ці клітинки
      ship.cells.each { |r, c| area_around(r, c).each { |nr, nc| @opened[nr][nc] = true } }
      :sunk
    end

    def ship_at(row, col)
      @grid[row][col]
    end

    def opened?(row, col)
      @opened[row][col]
    end

    def all_sunk?
      @ships.all?(&:sunk?)
    end

    def ships_left
      @ships.count { |ship| !ship.sunk? }
    end

    # Клітинки, у які ще не стріляли
    def closed_cells
      all_cells.reject { |row, col| @opened[row][col] }
    end

    # Рядки для показу: заголовок із літерами і 10 рядків поля.
    # show_ships: true — своє поле (кораблі видно), false — поле суперника.
    def render(show_ships:)
      rows = Array.new(SIZE) do |row|
        cells = Array.new(SIZE) { |col| symbol(row, col, show_ships) }
        format("%2d %s", row + 1, cells.join(" "))
      end
      ["   #{LETTERS.join(' ')}"] + rows
    end

    private

    def symbol(row, col, show_ships)
      ship = @grid[row][col]
      return ship ? HIT : MISS if @opened[row][col]

      ship && show_ships ? SHIP : UNKNOWN
    end

    # Клітинка разом із сусідніми (зокрема діагональними), що лежать на полі
    def area_around(row, col)
      cells = []
      (row - 1..row + 1).each do |r|
        (col - 1..col + 1).each { |c| cells << [r, c] if Coordinates.inside?(r, c) }
      end
      cells
    end

    # Випадкове місце, куди можна поставити корабель розміру size
    def random_position(size, random)
      options = positions(size).select { |cells| can_place?(cells) }
      raise PlacementError, "немає місця для корабля на #{size} клітинки." if options.empty?

      options.sample(random: random)
    end

    # Усі можливі положення корабля: горизонтальні й вертикальні
    def positions(size)
      all_cells.each_with_object([]) do |(row, col), result|
        result << Array.new(size) { |i| [row, col + i] } if col + size <= SIZE
        result << Array.new(size) { |i| [row + i, col] } if size > 1 && row + size <= SIZE
      end
    end

    def all_cells
      (0...SIZE).to_a.product((0...SIZE).to_a)
    end

    def remove_ships
      @grid.each { |row| row.fill(nil) }
      @ships.clear
    end
  end
end
