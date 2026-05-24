class ApplicationService
  def self.call(**args) = new(**args).call

  private

  def success(data = nil) = ServiceResult.success(data:)
  def failure(error_code) = ServiceResult.failure(error_code:)
end
