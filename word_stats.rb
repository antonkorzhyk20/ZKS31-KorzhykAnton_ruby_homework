# Завдання 1: статистика слів у рядку

def word_stats(text)
  words = text.scan(/[[:alpha:]'-]+/)

  {
    count: words.size,
    longest: words.max_by(&:length),
    unique: words.map(&:downcase).uniq.size
  }
end

if __FILE__ == $PROGRAM_NAME
  print "Введіть рядок тексту: "
  text = gets.to_s.chomp

  stats = word_stats(text)

  if stats[:count].zero?
    puts "У рядку немає слів."
  else
    puts "Кількість слів: #{stats[:count]}"
    puts "Найдовше слово: #{stats[:longest]}"
    puts "Унікальних слів: #{stats[:unique]}"
  end
end
