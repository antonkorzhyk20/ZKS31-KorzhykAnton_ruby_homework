# Тести для лабораторної роботи 2. Запуск: ruby test_cake.rb
# Minitest постачається разом із Ruby, встановлювати нічого не потрібно.

require "minitest/autorun"
require "rbconfig"
require_relative "cake"

class CakeTest < Minitest::Test
  def test_example_with_two_raisins
    cake = "........\n..o.....\n...o....\n........"
    assert_equal ["........\n..o.....", "...o....\n........"], cut(cake)
  end

  def test_widest_first_piece_wins
    # Тут три рішення (горизонтальне, вертикальне, хрест-навхрест).
    # Правильне — горизонтальне: перший шматок має найбільшу ширину (8).
    cake = ".o......\n......o.\n....o...\n..o....."
    assert_equal [".o......", "......o.", "....o...", "..o....."], cut(cake)
  end

  def test_pieces_of_different_shapes
    cake = ".o.o....\n........\n....o...\n........\n.....o..\n........"
    expected = [".o\n..\n..\n..\n..\n..", ".o....\n......", "..o...\n......", "...o..\n......"]
    assert_equal expected, cut(cake)
  end

  def test_no_solution_gives_empty_array
    assert_equal [], cut("oo.\n...") # шматок площею 3 завжди захоплює обидві родзинки
    assert_equal [], cut("o.o")      # 3 клітинки не діляться на 2 рівні шматки
  end

  def test_invalid_cake_gives_empty_array
    assert_equal [], cut("o.\n.")      # рядки різної довжини
    assert_equal [], cut("o.\n.x")     # недопустимий символ
    assert_equal [], cut("o...\n....") # лише одна родзинка
  end

  def test_error_messages
    assert_nil cake_error(parse_cake("o.\n.o"))
    assert_match "порожній", cake_error(parse_cake(""))
    assert_match "однакової довжини", cake_error(parse_cake("o.\n.o."))
    assert_match "Недопустимі символи: x", cake_error(parse_cake("o.\n.x"))
    assert_match "від 2 до 9", cake_error(parse_cake("o" * 10))
  end

  def test_spaces_and_cyrillic_o_are_accepted
    assert_equal [".o.", "o.."], cut("  . \u{43E} .\n O . .")
  end

  def test_format_like_in_task
    pieces = ["........\n..o.....", "...o....\n........"]
    assert_equal "[\n  ........\n  ..o.....\n,\n  ...o....\n  ........\n]", format_pieces(pieces)
    assert_equal "[]", format_pieces([])
  end

  def test_cut_map
    grid = parse_cake(".o.o....\n........\n....o...\n........\n.....o..\n........")
    expected = %w[11222222 11222222 11333333 11333333 11444444 11444444]
    assert_equal expected, cut_map(grid, cut_rectangles(grid))
  end

  def test_console_program
    output = IO.popen([RbConfig.ruby, File.join(__dir__, "main.rb")], "r+") do |io|
      io.puts "1", ".o", "o.", "", "5", "0"
      io.close_write
      io.read.force_encoding("UTF-8")
    end

    assert_includes output, "Площа кожного шматка: 2"
    assert_includes output, 'Масив Ruby: [".o", "o."]'
    assert_includes output, "Невірний вибір"
  end
end
