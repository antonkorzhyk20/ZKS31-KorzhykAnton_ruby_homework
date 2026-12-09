# frozen_string_literal: true

# Lab 7: event processing system (EventBus)
# Student: Anton Korzhyk, group ZKS-31

# Event bus with subscriptions, filters, middleware, error handlers and statistics.
class EventBus
  include Enumerable

  def initialize
    @subscribers = Hash.new { |hash, event| hash[event] = [] }
    @filters = Hash.new { |hash, event| hash[event] = [] }
    @middlewares = []
    @error_handlers = []
    @history = []
    @last_id = 0
  end

  def subscribe(event, &handler)
    raise ArgumentError, 'subscribe needs a block' unless handler

    @last_id += 1
    @subscribers[event] << { id: @last_id, handler: handler }
    @last_id
  end

  def unsubscribe(event, id)
    !@subscribers[event].reject! { |subscriber| subscriber[:id] == id }.nil?
  end

  def use(middleware)
    @middlewares << middleware
    self
  end

  def add_filter(event, predicate)
    @filters[event] << predicate
    self
  end

  def on_error(&handler)
    @error_handlers << handler
    self
  end

  def publish(event, payload)
    record = { event: event, status: :filtered, handled: 0, errors: 0 }
    @history << record
    return false unless @filters[event].all? { |filter| filter.call(payload) }

    record[:status] = :stopped # stays so if a middleware does not call next_handler
    run_middlewares(payload) do |data|
      record[:status] = :delivered
      notify(event, data, record)
    end
    record[:status] == :delivered
  end

  # iterates over the history of publications
  def each(&block)
    return enum_for(:each) unless block

    @history.each(&block)
    self
  end

  def stats
    {
      published: count,
      successful_calls: sum { |record| record[:handled] },
      errors: sum { |record| record[:errors] },
      rejected: count { |record| record[:status] != :delivered }
    }
  end

  private

  # the first registered middleware is called first, the block is the last step
  def run_middlewares(payload, &last_step)
    chain = @middlewares.reverse.reduce(last_step) do |next_handler, middleware|
      ->(data) { middleware.call(data, next_handler) }
    end
    chain.call(payload)
  end

  def notify(event, payload, record)
    @subscribers[event].dup.each do |subscriber|
      subscriber[:handler].call(payload)
      record[:handled] += 1
    rescue StandardError => e
      record[:errors] += 1
      @error_handlers.each { |handler| handler.call(event, e, subscriber[:id]) }
    end
  end
end

def create_rate_limiter(limit)
  used = 0
  lambda do |_payload|
    return false if used >= limit

    used += 1
    true
  end
end

bus = EventBus.new
journal = []
counter = 0

logger = lambda do |payload, next_handler|
  journal << payload
  next_handler.call(payload)
end
numbering = proc do |payload, next_handler|
  counter += 1
  next_handler.call(payload.merge(seq: counter))
end
test_guard = lambda do |payload, next_handler|
  next_handler.call(payload) unless payload[:test]
end
bus.use(logger).use(numbering).use(test_guard)
bus.on_error { |event, error, id| puts "  error in #{event}, subscriber ##{id}: #{error.message}" }

puts '1. Subscribers, middleware and error handling'
welcome_id = bus.subscribe(:user_registered) do |user|
  puts "  welcome email to #{user[:email]} (event ##{user[:seq]})"
end
crm_id = bus.subscribe(:user_registered) { |_user| raise 'CRM is not available' }
mailing_id = bus.subscribe(:user_registered) { |user| puts "  #{user[:name]} added to the mailing list" }
puts "  subscriber IDs: #{[welcome_id, crm_id, mailing_id].join(', ')}"
bus.publish(:user_registered, name: 'Anton', email: 'anton@example.com')
puts "  the first middleware got: #{journal.last}"

puts "\n2. Middleware stops a test event"
delivered = bus.publish(:user_registered, name: 'Test', email: 'test@example.com', test: true)
puts "  delivered: #{delivered}"

puts "\n3. Filters"
bus.add_filter(:order_paid, ->(order) { order[:amount].positive? })
bus.add_filter(:order_paid, ->(order) { %w[UAH USD EUR].include?(order[:currency]) })
bus.subscribe(:order_paid) { |order| puts "  order #{order[:id]} paid: #{order[:amount]} #{order[:currency]}" }
[{ id: 1, amount: 250, currency: 'UAH' }, { id: 2, amount: 0, currency: 'UAH' },
 { id: 3, amount: 40, currency: 'GBP' }].each do |order|
  puts "  order #{order[:id]} rejected by filters" unless bus.publish(:order_paid, order)
end

puts "\n4. Rate limiter: no more than 3 SMS"
bus.add_filter(:sms, create_rate_limiter(3))
bus.subscribe(:sms) { |sms| puts "  SMS sent to #{sms[:phone]}" }
1.upto(5) do |i|
  phone = "+38050000000#{i}"
  puts "  SMS to #{phone} rejected by the rate limiter" unless bus.publish(:sms, phone: phone)
end

puts "\n5. Unsubscribe"
puts "  unsubscribe ##{welcome_id}: #{bus.unsubscribe(:user_registered, welcome_id)}"
puts "  unsubscribe ##{welcome_id} again: #{bus.unsubscribe(:user_registered, welcome_id)}"
bus.publish(:user_registered, name: 'Olena', email: 'olena@example.com')

puts "\n6. Statistics"
bus.stats.each { |name, value| puts "  #{name}: #{value}" }
by_event = bus.group_by { |record| record[:event] }.transform_values(&:size)
puts "  publications by event: #{by_event}"
