require "json"

module Battleship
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
      # пошкоджений файл не повинен зупиняти гру
      @wins = 0
      @losses = 0
    end

    def save
      File.write(@path, JSON.generate("wins" => @wins, "losses" => @losses))
    rescue SystemCallError => e
      warn "Не вдалося зберегти статистику: #{e.message}"
    end

    def count(value)
      number = Integer(value, exception: false)
      number && number >= 0 ? number : 0
    end
  end
end
