# Лабораторна робота 5 — Expense Tracker: власні класи помилок

module ExpenseTracker
  # Некоректні дані: неправильне введення користувача або поганий запис у файлі
  class ValidationError < StandardError; end

  # Файл не вдалося прочитати або записати
  class StorageError < StandardError; end

  # Введення закінчилося (Ctrl+D / Ctrl+Z) — програма завершує роботу
  class InputClosed < StandardError; end
end
