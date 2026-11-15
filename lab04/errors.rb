# Лабораторна робота 4 — «Морський бій»: власні класи помилок

module Battleship
  # Помилка через некоректну дію гравця. Гра перехоплює її (rescue),
  # показує повідомлення і просить зробити хід ще раз.
  class GameError < StandardError; end

  # Координати введено неправильно, наприклад «Z99» або «привіт»
  class InvalidCoordinateError < GameError; end

  # Постріл у клітинку, яка вже відкрита
  class AlreadyShotError < GameError; end

  # Кораблі не вдалося розставити — тоді розстановку починаємо заново
  class PlacementError < StandardError; end
end
