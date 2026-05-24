class ApplicationController < ActionController::API
  before_action :set_current_tenant

  rescue_from ActiveRecord::RecordNotFound, with: :render_not_found
  rescue_from ActiveRecord::RecordInvalid, with: :render_unprocessable_entity
  rescue_from ActionController::ParameterMissing, with: :render_bad_request

  private

  def set_current_tenant
    tenant_id = request.headers["X-Tenant-Id"]
    Current.tenant = tenant_id if tenant_id.present?
  end

  def render_not_found(exception)
    render json: { error: "not_found", message: exception.message }, status: :not_found
  end

  def render_unprocessable_entity(exception)
    render json: { error: "unprocessable_entity", errors: exception.record.errors }, status: :unprocessable_entity
  end

  def render_bad_request(exception)
    render json: { error: "bad_request", message: exception.message }, status: :bad_request
  end
end
