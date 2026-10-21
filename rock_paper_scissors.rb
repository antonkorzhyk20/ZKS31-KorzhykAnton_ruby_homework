# Завдання 3: гра "Камінь, ножиці, папір"

CHOICES = {
  "1" => "Камінь",
  "2" => "Ножиці",
  "3" => "Папір"
}.freeze

# Що перемагає кожен варіант
BEATS = {
  "Камінь" => "Ножиці",
  "Ножиці" => "Папір",
  "Папір" => "Камінь"
}.freeze

def round_result(player, computer)
  return :draw if player == computer

  BEATS[player] == computer ? :player : :computer
end

def print_stats(stats)
  puts "Рахунок: ви #{stats[:player]} | комп'ютер #{stats[:computer]} | " \
       "нічиїх #{stats[:draw]} | раундів #{stats[:rounds]}"
end

def play_game
  stats = { player: 0, computer: 0, draw: 0, rounds: 0 }

  loop do
    puts
    puts "Оберіть: 1 - Камінь, 2 - Ножиці, 3 - Папір, 0 - Вихід"
    print "> "
    input = gets
    break if input.nil?

    input = input.strip
    break if input == "0"

    player = CHOICES[input]
    unless player
      puts "Невірний вибір, спробуйте ще раз."
      next
    end

    computer = CHOICES.values.sample
    puts "Ваш вибір: #{player}"
    puts "Вибір комп'ютера: #{computer}"

    result = round_result(player, computer)
    case result
    when :player   then puts "Ви перемогли!"
    when :computer then puts "Комп'ютер переміг!"
    else                puts "Нічия!"
    end

    stats[result] += 1
    stats[:rounds] += 1
    print_stats(stats)
  end

  puts
  puts "Гру завершено."
  print_stats(stats)
end

play_game if __FILE__ == $PROGRAM_NAME
