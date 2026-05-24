class CreateCustomerService < ApplicationService
  DUPLICATE_EMAIL_HINT = /email/i

  def initialize(store_id:, first_name:, last_name:, email:, address_attrs:)
    @store_id      = store_id
    @first_name    = first_name
    @last_name     = last_name
    @email         = email
    @address_attrs = address_attrs || {}
  end

  def call
    store = Store.find_by(id: @store_id)
    return failure(:not_found) unless store

    customer = build_customer!(store)
    success(customer)
  rescue ActiveRecord::RecordInvalid => e
    failure(translate_error(e))
  end

  private

  def build_customer!(store)
    ActiveRecord::Base.transaction do
      address = Address.new(@address_attrs)
      raise ActiveRecord::RecordInvalid.new(address) unless address.save
      Customer.create!(
        store:, address:,
        first_name: @first_name, last_name: @last_name, email: @email,
        activebool: true, active: 1, create_date: Date.current
      )
    end
  end

  def translate_error(error)
    record = error.record
    return :invalid_address if record.is_a?(Address)
    return :duplicate_email if duplicate_email?(record)
    :invalid_customer
  end

  def duplicate_email?(record)
    record.errors[:email].any? { |msg| msg.match?(/taken|exist|duplicate/i) }
  end
end
