require "rspec/openapi"

RSpec::OpenAPI.path = Rails.root.join("swagger/v1/openapi.yaml").to_s
RSpec::OpenAPI.title = "Cars API"
RSpec::OpenAPI.application_version = "v1"
RSpec::OpenAPI.openapi_version = "3.0.3"
RSpec::OpenAPI.servers = [{ url: "/" }]
RSpec::OpenAPI.request_headers = %w[X-Webhook-Timestamp X-Webhook-Signature Idempotency-Key]
RSpec::OpenAPI.security_schemes = { bearerAuth: { type: "http", scheme: "bearer" } }

OPENAPI_TAGS = [
  [%r{/webhooks/}, "Webhooks"],
  [%r{/inspections}, "Inspections"],
  [%r{/offers}, "Offers"],
  [%r{/dealers}, "Dealers"],
  [%r{/cars}, "Cars"],
  [%r{/login}, "Login"],
  [%r{/stats}, "Stats"]
].freeze
OPENAPI_IGNORED_FIELDS = { car: :dealer_id, inspection: :car_id }.freeze
OPENAPI_LOGIN_REQUIRED = %i[post patch put delete].freeze
OPENAPI_PUBLIC = %w[/api/v1/login /api/v1/webhooks/inspections /api/v1/stats /api/v1/dealers /api/v1/cars/{car_id}/offers].freeze

RSpec::OpenAPI.post_process_hook = lambda do |_file, _records, spec|
  spec[:paths].each do |path, operations|
    tag = OPENAPI_TAGS.find { |pattern, _| path.to_s.match?(pattern) }&.last

    operations.each do |verb, operation|
      next unless operation.is_a?(Hash)

      operation[:tags] = [tag] if tag

      OPENAPI_IGNORED_FIELDS.each do |wrapper, field|
        fields = operation.dig(:requestBody, :content, :"application/json", :schema, :properties, wrapper)
        fields[:properties]&.delete(field) if fields
      end

      next if OPENAPI_PUBLIC.include?(path.to_s)

      operation[:security] = OPENAPI_LOGIN_REQUIRED.include?(verb) ? [{ bearerAuth: [] }] : [{ bearerAuth: [] }, {}]
    end
  end
end
