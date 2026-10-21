# Завдання 2: гра "Вгадай число"

def play_game
  secret = rand(1..100)
  attempts = 0

  puts "Я загадав число від 1 до 100. Спробуй вгадати!"

  loop do
    print "Твоє припущення: "
    input = gets
    if input.nil?
      puts "\nГру перервано. Загадане число: #{secret}"
      break
    end

    input = input.strip
    unless input.match?(/\A\d+\z/) && input.to_i.between?(1, 100)
      puts "Введи ціле число від 1 до 100."
      next
    end

    guess = input.to_i
    attempts += 1

    if guess < secret
      puts "Більше"
    elsif guess > secret
      puts "Менше"
    else
      puts "Вгадано! Кількість спроб: #{attempts}"
      break
    end
  end
end

play_game if __FILE__ == $PROGRAM_NAME
