class ApplicationController < ActionController::API
  include ActionController::HttpAuthentication::Token::ControllerMethods
  include Pundit::Authorization

  rescue_from ActiveRecord::RecordNotFound, with: :not_found
  rescue_from ActionController::ParameterMissing, with: :bad_request
  rescue_from Pundit::NotAuthorizedError, with: :hide_record

  private

  def current_user
    return @current_user if defined?(@current_user)

    @current_user = authenticate_with_http_token do |token, _options|
      User.find_by_token_for(:api, token)
    end
  end

  def require_login!
    render_error(:unauthorized, "Login required") unless current_user
  end

  def hide_record(error)
    model = error.record.is_a?(Class) ? error.record : error.record.class
    render_error(:not_found, "#{model.name} not found")
  end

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
