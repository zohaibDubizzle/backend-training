class ApplicationController < ActionController::API
  rescue_from ActiveRecord::RecordNotFound, with: :not_found
  rescue_from ActionController::ParameterMissing, with: :bad_request

  private

  def not_found(error)
    render_error(:not_found, "#{error.model || 'Record'} not found")
  end

  def bad_request(error)
    render_error(:bad_request, error.message)
  end

  def render_error(status, message, details = {})
    render json: { error: { status: Rack::Utils.status_code(status), message: message, details: details } }, status: status
  end
end
