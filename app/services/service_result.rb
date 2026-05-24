class ServiceResult < Data.define(:success?, :data, :error_code)
  def self.success(data: nil) = new(success?: true, data:, error_code: nil)
  def self.failure(error_code:) = new(success?: false, data: nil, error_code:)

  def failure? = !success?

  def deconstruct_keys(keys)
    { success?: success?, failure?: failure?, data:, error_code: }.then do |h|
      keys ? h.slice(*keys) : h
    end
  end
end
