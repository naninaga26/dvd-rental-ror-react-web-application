class Api::V1::BaseController < ApplicationController
  ACCEPT_HEADER = "application/vnd.dvdrental.v1+json".freeze

  before_action :enforce_accept_header

  private

  def enforce_accept_header
    return if request.headers["Accept"].to_s.include?(ACCEPT_HEADER)

    render json: { error: "not_acceptable", message: "Accept header must be #{ACCEPT_HEADER}" },
           status: :not_acceptable
  end

  def render_resource(object, serializer:, status: :ok)
    render json: serializer.new(object).serialize, status:
  end
end
