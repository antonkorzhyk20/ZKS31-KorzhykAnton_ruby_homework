require "csv"

HEADERS = %i[name subject grade].freeze

Record = Struct.new(:name, :subject, :grade)

class ValidationError < StandardError; end

def parse_grade(text)
  text = text.to_s.strip
  raise ValidationError, "оцінку не вказано" if text.empty?
  unless text.match?(/\A\d+\z/) && text.to_i <= 100
    raise ValidationError, "оцінка «#{text}» має бути цілим числом від 0 до 100"
  end

  text.to_i
end

def build_record(name, subject, grade)
  name = name.to_s.strip
  subject = subject.to_s.strip
  raise ValidationError, "ім'я студента не може бути порожнім" if name.empty?
  raise ValidationError, "назва предмета не може бути порожньою" if subject.empty?

  Record.new(name, subject, parse_grade(grade))
end

def find_record(records, name, subject)
  records.find { |r| r.name.casecmp?(name) && r.subject.casecmp?(subject) }
end

# Повертає коректні записи і список пропущених рядків із поясненням
def parse_records(text)
  table = CSV.parse(text, headers: true, header_converters: :symbol)
  unless (HEADERS - table.headers).empty?
    raise ValidationError, "перший рядок файлу має бути заголовком name,subject,grade"
  end

  records = []
  skipped = []
  table.each.with_index(2) do |row, line|
    next if row.fields.all? { |field| field.to_s.strip.empty? }

    record = build_record(row[:name], row[:subject], row[:grade])
    if find_record(records, record.name, record.subject)
      skipped << "рядок #{line}: оцінка #{record.name} з предмета #{record.subject} повторюється"
    else
      records << record
    end
  rescue ValidationError => e
    skipped << "рядок #{line}: #{e.message}"
  end
  [records, skipped]
end

def save_records(path, records)
  CSV.open(path, "w", encoding: "UTF-8") do |csv|
    csv << HEADERS
    records.each { |r| csv << [r.name, r.subject, r.grade] }
  end
end

def average(records)
  records.sum(&:grade).to_f / records.size
end

def student_averages(records)
  records.group_by(&:name).transform_values { |list| average(list) }
end

def subject_averages(records)
  records.group_by(&:subject).transform_values { |list| average(list) }
end

def score(value)
  format("%.2f", value)
end

def grade_line(name, list)
  "#{name}: #{list.map { |r| "#{r.subject} #{r.grade}" }.join(', ')}"
end

def grade_lines(records)
  records.group_by(&:name).map { |name, list| grade_line(name, list) }
end

def average_lines(averages)
  width = averages.keys.map(&:length).max
  averages.map { |key, value| "#{key.ljust(width)}  #{score(value)}" }
end

def extremes_lines(records)
  averages = student_averages(records)
  best = averages.values.max
  worst = averages.values.min
  [
    "Найвищий середній бал (#{score(best)}): #{names_with(averages, best)}",
    "Найнижчий середній бал (#{score(worst)}): #{names_with(averages, worst)}"
  ]
end

def names_with(averages, value)
  averages.select { |_name, avg| avg == value }.keys.join(", ")
end

def indented(lines)
  lines.map { |line| "  #{line}" }
end

def report_text(records)
  lines = [
    "Звіт про успішність студентів",
    "Сформовано: #{Time.now.strftime('%d.%m.%Y %H:%M')}",
    "",
    "Студентів: #{student_averages(records).size}, предметів: #{subject_averages(records).size}, " \
    "оцінок: #{records.size}",
    "Загальний середній бал: #{score(average(records))}",
    "",
    "Оцінки студентів:",
    *indented(grade_lines(records)),
    "",
    "Середній бал студентів:",
    *indented(average_lines(student_averages(records))),
    "",
    *extremes_lines(records),
    "",
    "Середній бал за предметами:",
    *indented(average_lines(subject_averages(records)))
  ]
  "#{lines.join("\n")}\n"
end
