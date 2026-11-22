module Battleship
  class Ship
    attr_reader :cells

    def initialize(cells)
      @cells = cells
      @hits = 0
    end

    def size
      @cells.size
    end

    def hit
      @hits += 1
    end

    def sunk?
      @hits >= size
    end
  end
end
