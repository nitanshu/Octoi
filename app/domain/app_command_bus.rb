# app/domain/app_command_bus.rb
class AppCommandBus
    def initialize(bus: Arkency::CommandBus.new)
      @bus = bus
    end
  
    def register(command_class, handler = nil, &block)
      @bus.register(command_class, handler, &block)
    end
  
    def call(command)
      command.validate! if command.respond_to?(:validate!)
  
      ActiveRecord::Base.transaction do
        @bus.call(command)
      end
    end
  end