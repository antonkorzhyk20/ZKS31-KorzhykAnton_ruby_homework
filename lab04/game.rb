# Лабораторна робота 4 — «Морський бій»: одна партія гравця проти комп'ютера

require_relative "board"
require_relative "computer_player"

module Battleship
  class Game
    SHIP_NAMES = { 4 => "чотирипалубний", 3 => "трипалубний", 2 => "двопалубний", 1 => "однопалубний" }.freeze
    LEGEND = "# — корабель, X — влучання, * — промах, . — клітинка, у яку ще не стріляли".freeze
    PROMPT = "Ваш постріл (наприклад, B7) або q — вийти в меню: ".freeze

    attr_reader :player_board, :computer_board

    def initialize(input: $stdin, output: $stdout, random: Random.new)
      @input = input
      @output = output
      @player_board = Board.new
      @computer_board = Board.new
      @player_board.place_fleet(random)
      @computer_board.place_fleet(random)
      @computer = ComputerPlayer.new(random)
    end

    # Грає партію до кінця. Повертає :win, :loss або :quit (гравець вийшов у меню).
    def play
      @output.puts "Кораблі розставлено. Ви стріляєте першим."
      loop do
        result = player_turn
        result ||= computer_turn
        next unless result

        show_result(result)
        return result
      end
    end

    private

    # Хід гравця: стріляє, доки влучає. Повертає :win, :quit або nil (промах — черга комп'ютера).
    def player_turn
      show_boards
      loop do
        @output.print PROMPT
        line = @input.gets
        return :quit if line.nil? # введення закінчилось

        text = line.scrub.strip
        return :quit if text.casecmp?("q")

        begin
          row, col = Coordinates.parse(text)
          result = @computer_board.fire(row, col)
        rescue GameError => e
          @output.puts "Помилка: #{e.message}"
          next # той самий хід: просимо ввести координати ще раз
        end

        @output.puts "Ваш постріл #{Coordinates.to_text(row, col)}: #{describe(result, @computer_board, row, col)}"
        return nil if result == :miss
        return :win if @computer_board.all_sunk?

        show_boards # влучили — стріляємо ще раз
      end
    end

    # Хід комп'ютера: стріляє, доки влучає. Повертає :loss або nil (промах — черга гравця).
    def computer_turn
      loop do
        row, col = @computer.choose_target(@player_board)
        result = @player_board.fire(row, col)
        @computer.remember([row, col], result)

        @output.puts "Постріл комп'ютера #{Coordinates.to_text(row, col)}: #{describe(result, @player_board, row, col)}"
        return nil if result == :miss
        return :loss if @player_board.all_sunk?
      end
    end

    def describe(result, board, row, col)
      case result
      when :miss then "промах."
      when :hit then "влучання!"
      else "#{SHIP_NAMES[board.ship_at(row, col).size]} корабель знищено!"
      end
    end

    def show_result(result)
      @output.puts
      case result
      when :win then @output.puts "Вітаємо! Ви знищили всі кораблі комп'ютера."
      when :loss then @output.puts "Поразка: комп'ютер знищив усі ваші кораблі."
      else @output.puts "Гру завершено достроково."
      end
      show_boards(reveal: true) # показуємо, де стояли кораблі комп'ютера
    end

    # Обидва поля поруч: ліворуч своє, праворуч — комп'ютера
    def show_boards(reveal: false)
      left = ["   Ваше поле (кораблів: #{@player_board.ships_left})"] +
             @player_board.render(show_ships: true)
      right = ["   Поле комп'ютера (кораблів: #{@computer_board.ships_left})"] +
              @computer_board.render(show_ships: reveal)
      @output.puts
      left.zip(right) { |l, r| @output.puts "#{l.ljust(30)}#{r}" }
      @output.puts LEGEND
    end
  end
end
