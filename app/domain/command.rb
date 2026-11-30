# app/domain/command.rb
class Command
    include ActiveModel::Model
    include ActiveModel::Attributes
    include ActiveModel::Validations
  
    class ValidationError < StandardError
      attr_reader :errors
  
      def initialize(errors)
        @errors = errors
        super(errors.full_messages.join(", "))
      end
    end
  
    def validate!
      raise ValidationError, errors unless valid?
  
      self
    end
  end