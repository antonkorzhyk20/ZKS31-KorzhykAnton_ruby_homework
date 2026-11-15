# Лабораторна робота 4 — «Морський бій»: статистика перемог і поразок

require "json"

module Battleship
  # Рахує перемоги й поразки і зберігає їх у файл, щоб вони не зникали між запусками
  class Statistics
    attr_reader :wins, :losses

    def initialize(path)
      @path = path
      @wins = 0
      @losses = 0
      load
    end

    def add_win
      @wins += 1
      save
    end

    def add_loss
      @losses += 1
      save
    end

    def to_s
      "Перемог: #{@wins}, поразок: #{@losses}"
    end

    private

    def load
      return unless File.exist?(@path)

      data = JSON.parse(File.read(@path))
      return unless data.is_a?(Hash)

      @wins = count(data["wins"])
      @losses = count(data["losses"])
    rescue JSON::ParserError, SystemCallError
      # Пошкоджений або недоступний файл не повинен зупиняти гру — рахуємо з нуля
      @wins = 0
      @losses = 0
    end

    def save
      File.write(@path, JSON.generate("wins" => @wins, "losses" => @losses))
    rescue SystemCallError => e
      warn "Не вдалося зберегти статистику: #{e.message}"
    end

    # Невід'ємне ціле число з файлу, інакше 0
    def count(value)
      number = Integer(value, exception: false)
      number && number >= 0 ? number : 0
    end
  end
end
