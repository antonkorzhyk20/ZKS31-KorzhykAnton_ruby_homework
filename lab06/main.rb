# Лабораторна робота 6 — аналіз успішності студентів (CSV)

require_relative "students"

MENU = [
  "1 - Список студентів та їхніх оцінок",
  "2 - Середній бал кожного студента",
  "3 - Студенти з найвищим і найнижчим середнім балом",
  "4 - Середній бал за кожним предметом",
  "5 - Пошук студента за іменем",
  "6 - Додати оцінку",
  "7 - Змінити оцінку",
  "8 - Видалити оцінку",
  "9 - Сформувати звіт у report.txt",
  "0 - Вихід"
].freeze

NEEDS_DATA = %w[1 2 3 4 5 9].freeze

def ask(prompt)
  print prompt
  # введення з консолі може бути не в UTF-8, а файл зберігається в UTF-8
  $stdin.readline.encode("UTF-8", invalid: :replace, undef: :replace).scrub.strip
end

def load_data(path)
  unless File.exist?(path)
    puts "Файл #{path} не знайдено — починаємо з порожнього списку."
    return []
  end

  text = File.read(path, encoding: "bom|utf-8")
  if text.scrub.strip.empty?
    puts "Файл #{path} порожній — даних поки немає."
    return []
  end

  records, skipped = parse_records(text)
  unless skipped.empty?
    puts "Некоректні рядки пропущено (після першої зміни даних їх не буде у файлі):"
    skipped.each { |message| puts "  #{message}" }
  end
  puts "Завантажено оцінок: #{records.size}."
  records
rescue CSV::MalformedCSVError, ValidationError, SystemCallError => e
  puts "Не вдалося прочитати файл #{path}: #{e.message}"
  puts "Виправте файл і запустіть програму знову."
  exit 1
end

def existing_record(records)
  name = ask("Ім'я студента: ")
  subject = ask("Предмет: ")
  record = find_record(records, name, subject)
  raise ValidationError, "оцінку #{name} з предмета #{subject} не знайдено" unless record

  record
end

def search_student(records)
  query = ask("Ім'я студента (або його частина): ")
  raise ValidationError, "введіть ім'я для пошуку" if query.empty?

  found = records.select { |r| r.name.downcase.include?(query.downcase) }
  if found.empty?
    puts "Студента «#{query}» не знайдено."
    return
  end

  found.group_by(&:name).each do |name, list|
    puts "#{grade_line(name, list)} — середній бал #{score(average(list))}"
  end
end

def add_grade(records, path)
  record = build_record(ask("Ім'я студента: "), ask("Предмет: "), ask("Оцінка (0–100): "))
  existing = find_record(records, record.name, record.subject)
  if existing
    raise ValidationError, "у #{existing.name} вже є оцінка з предмета #{existing.subject} " \
                           "(#{existing.grade}), її можна змінити пунктом 7"
  end

  # пишемо ім'я та предмет так само, як вони вже є у файлі
  record.name = records.map(&:name).find { |name| name.casecmp?(record.name) } || record.name
  record.subject = records.map(&:subject).find { |subject| subject.casecmp?(record.subject) } || record.subject

  save_records(path, records + [record])
  records << record
  puts "Оцінку додано: #{record.name}, #{record.subject} — #{record.grade}."
end

def edit_grade(records, path)
  record = existing_record(records)
  puts "Поточна оцінка: #{record.grade}"
  grade = parse_grade(ask("Нова оцінка (0–100): "))

  updated = records.map { |r| r.equal?(record) ? Record.new(r.name, r.subject, grade) : r }
  save_records(path, updated)
  records.replace(updated)
  puts "Оцінку змінено: #{record.name}, #{record.subject} — #{grade}."
end

def delete_grade(records, path)
  record = existing_record(records)
  answer = ask("Видалити оцінку #{record.name}, #{record.subject} — #{record.grade}? (так/ні): ")
  unless %w[так т yes y].include?(answer.downcase)
    puts "Видалення скасовано."
    return
  end

  updated = records.reject { |r| r.equal?(record) }
  save_records(path, updated)
  records.replace(updated)
  puts "Оцінку видалено."
end

def save_report(records, path)
  report_path = File.join(File.dirname(path), "report.txt")
  text = report_text(records)
  File.write(report_path, text, encoding: "UTF-8")
  puts text
  puts "Звіт збережено у файл #{report_path}."
end

path = ARGV[0] || File.join(__dir__, "students.csv")
records = load_data(path)

begin
  loop do
    puts
    puts "Аналіз успішності студентів"
    puts MENU
    choice = ask("> ")
    break if choice == "0"

    if NEEDS_DATA.include?(choice) && records.empty?
      puts "Даних ще немає — спершу додайте оцінки."
      next
    end

    case choice
    when "1" then puts grade_lines(records)
    when "2" then puts average_lines(student_averages(records))
    when "3" then puts extremes_lines(records)
    when "4" then puts average_lines(subject_averages(records))
    when "5" then search_student(records)
    when "6" then add_grade(records, path)
    when "7" then edit_grade(records, path)
    when "8" then delete_grade(records, path)
    when "9" then save_report(records, path)
    else puts "Невідомий пункт меню. Введіть число від 0 до 9."
    end
  rescue ValidationError => e
    puts "Помилка: #{e.message}."
  rescue SystemCallError => e
    puts "Не вдалося записати файл (#{e.message}). Дані не змінено."
  end
rescue EOFError, Interrupt
  puts
end
puts "Роботу завершено."
