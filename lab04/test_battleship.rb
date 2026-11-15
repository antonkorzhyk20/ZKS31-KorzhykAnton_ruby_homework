# Тести для лабораторної роботи 4. Запуск: ruby test_battleship.rb
# Minitest постачається разом із Ruby, встановлювати нічого не потрібно.

require "minitest/autorun"
require "stringio"
require "tmpdir"
require "rbconfig"
require_relative "game"
require_relative "statistics"

class BattleshipTest < Minitest::Test
  include Battleship

  def test_coordinates
    assert_equal [0, 0], Coordinates.parse("A1")
    assert_equal [9, 9], Coordinates.parse("j10")
    assert_equal [6, 1], Coordinates.parse("  b 7 ")
    assert_equal "B7", Coordinates.to_text(6, 1)
  end

  def test_wrong_coordinates_raise_own_error
    ["", "B", "7", "7B", "K1", "A0", "A11", "AA1", "B7!", "\xFF1"].each do |text|
      assert_raises(InvalidCoordinateError, text.inspect) { Coordinates.parse(text) }
    end
  end

  def test_fleet_is_placed_by_the_rules
    200.times do |seed|
      board = Board.new
      board.place_fleet(Random.new(seed))

      assert_equal [4, 3, 3, 2, 2, 2, 1, 1, 1, 1], board.ships.map(&:size).sort.reverse
      assert board.ships.all? { |ship| straight?(ship.cells) }, "корабель не прямий (seed #{seed})"
      refute touching?(board.ships), "кораблі торкаються (seed #{seed})"
    end
  end

  def test_ships_cannot_overlap_or_touch
    board = Board.new
    board.add_ship([[0, 0], [0, 1]])

    refute board.can_place?([[0, 1]])         # перетин
    refute board.can_place?([[1, 0], [1, 1]]) # торкається боком
    refute board.can_place?([[1, 2]])         # торкається кутом
    refute board.can_place?([[9, 10]])        # за межами поля
    assert board.can_place?([[0, 3]])         # через одну клітинку — можна
    assert_raises(PlacementError) { board.add_ship([[1, 2]]) }
  end

  def test_shots_miss_hit_sink_and_repeat
    board = Board.new
    board.add_ship([[4, 4], [4, 5]])

    assert_equal :miss, board.fire(0, 0)
    assert_equal :hit, board.fire(4, 4)
    refute board.all_sunk?
    assert_equal :sunk, board.fire(4, 5)
    assert board.all_sunk?

    assert_raises(AlreadyShotError) { board.fire(0, 0) } # повторний постріл
    assert_raises(AlreadyShotError) { board.fire(3, 3) } # біля знищеного корабля — вже відкрито
    refute board.opened?(2, 2)
  end

  def test_board_symbols
    board = Board.new
    board.add_ship([[0, 0]])
    board.fire(1, 5)

    assert_equal "   A B C D E F G H I J", board.render(show_ships: true)[0]
    assert_equal " 1 # . . . . . . . . .", board.render(show_ships: true)[1]
    assert_equal " 1 . . . . . . . . . .", board.render(show_ships: false)[1] # чужий корабель не видно
    assert_equal " 2 . . . . . * . . . .", board.render(show_ships: false)[2]

    board.fire(0, 0)
    assert_equal " 1 X * . . . . . . . .", board.render(show_ships: false)[1]
    assert_equal "10 . . . . . . . . . .", board.render(show_ships: false)[10]
  end

  def test_computer_never_repeats_a_shot
    50.times do |seed|
      random = Random.new(seed)
      board = Board.new
      board.place_fleet(random)
      computer = ComputerPlayer.new(random)
      shots = 0

      until board.all_sunk?
        cell = computer.choose_target(board)
        computer.remember(cell, board.fire(*cell)) # повтор кинув би AlreadyShotError
        shots += 1
      end
      assert shots <= 100
    end
  end

  def test_computer_finishes_a_wounded_ship
    board = Board.new
    board.add_ship([[5, 3], [5, 4], [5, 5]])
    computer = ComputerPlayer.new(Random.new(1))

    computer.remember([5, 4], board.fire(5, 4))
    assert_includes [[4, 4], [6, 4], [5, 3], [5, 5]], computer.choose_target(board)

    computer.remember([5, 5], board.fire(5, 5))
    assert_includes [[5, 3], [5, 6]], computer.choose_target(board) # далі вздовж лінії
  end

  def test_player_wins_by_sinking_all_ships
    game, input, output = new_game(1)
    cells = game.computer_board.ships.flat_map(&:cells)
    input.string = lines("Z9", "hello", "", *cells.map { |row, col| Coordinates.to_text(row, col) })

    assert_equal :win, game.play
    text = output.string
    assert_includes text, "Помилка: стовпець має бути від A до J."
    assert_includes text, "Помилка: введіть літеру стовпця і номер рядка, наприклад B7."
    assert_includes text, "чотирипалубний корабель знищено!"
    assert_includes text, "Вітаємо! Ви знищили всі кораблі комп'ютера."
    refute_includes text, "Постріл комп'ютера" # гравець жодного разу не промахнувся
  end

  def test_computer_wins_when_player_always_misses
    game, input, output = new_game(2)
    water = (0...SIZE).to_a.product((0...SIZE).to_a).reject { |row, col| game.computer_board.ship_at(row, col) }
    input.string = lines(*water.map { |row, col| Coordinates.to_text(row, col) })

    assert_equal :loss, game.play
    assert_includes output.string, "Поразка: комп'ютер знищив усі ваші кораблі."
    assert game.player_board.all_sunk?
  end

  def test_repeated_shot_and_early_exit
    game, input, output = new_game(3)
    input.string = lines("A1", "A1", "q")

    assert_equal :quit, game.play
    assert_includes output.string, "Помилка: клітинка A1 вже відкрита, оберіть іншу."
    assert_includes output.string, "Гру завершено достроково."
  end

  def test_end_of_input_does_not_crash
    game, input, _output = new_game(4)
    input.string = ""
    assert_equal :quit, game.play
  end

  def test_statistics_are_saved_between_runs
    Dir.mktmpdir do |dir|
      path = File.join(dir, "stats.json")
      stats = Statistics.new(path)
      stats.add_win
      stats.add_loss
      stats.add_win

      again = Statistics.new(path)
      assert_equal "Перемог: 2, поразок: 1", again.to_s
    end
  end

  def test_broken_statistics_file_does_not_crash
    Dir.mktmpdir do |dir|
      path = File.join(dir, "stats.json")
      ["{не json", "[1, 2]", '{"wins": "багато", "losses": -3}'].each do |content|
        File.write(path, content)
        assert_equal "Перемог: 0, поразок: 0", Statistics.new(path).to_s
      end
    end
  end

  def test_menu
    output = IO.popen([RbConfig.ruby, File.join(__dir__, "main.rb")], "r+") do |io|
      io.puts "2", "7", "1", "q", "0"
      io.close_write
      io.read.force_encoding("UTF-8")
    end

    assert_includes output, "Правила гри «Морський бій»"
    assert_includes output, "Невірний вибір, спробуйте ще раз."
    assert_includes output, "Гру завершено достроково."
    assert_match(/Перемог: \d+, поразок: \d+/, output)
  end

  private

  def new_game(seed)
    input = StringIO.new
    output = StringIO.new
    [Game.new(input: input, output: output, random: Random.new(seed)), input, output]
  end

  def lines(*texts)
    texts.map { |text| "#{text}\n" }.join
  end

  def straight?(cells)
    rows = cells.map(&:first)
    cols = cells.map(&:last)
    (rows.uniq.size == 1 && cols.sort.each_cons(2).all? { |a, b| b == a + 1 }) ||
      (cols.uniq.size == 1 && rows.sort.each_cons(2).all? { |a, b| b == a + 1 })
  end

  def touching?(ships)
    ships.combination(2).any? do |a, b|
      a.cells.product(b.cells).any? { |(r1, c1), (r2, c2)| (r1 - r2).abs <= 1 && (c1 - c2).abs <= 1 }
    end
  end
end
