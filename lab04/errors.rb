module Battleship
  # Помилки, після яких гравець повторює хід
  class GameError < StandardError; end
  class InvalidCoordinateError < GameError; end
  class AlreadyShotError < GameError; end

  class PlacementError < StandardError; end
end
