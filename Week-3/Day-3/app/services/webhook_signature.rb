class WebhookSignature
  MAX_AGE = 5.minutes

  def self.secret
    ENV.fetch("INSPECTION_WEBHOOK_SECRET") do
      raise KeyError, "INSPECTION_WEBHOOK_SECRET is not set" unless Rails.env.local?

      "dev-inspection-secret"
    end
  end

  def self.sign(body, timestamp, secret: self.secret)
    "sha256=" + OpenSSL::HMAC.hexdigest("SHA256", secret, "#{timestamp}.#{body}")
  end

  def self.valid?(body:, timestamp:, signature:, now: Time.current)
    return false if timestamp.blank? || signature.blank?
    return false unless timestamp.to_s.match?(/\A\d+\z/)
    return false if (now.to_i - timestamp.to_i).abs > MAX_AGE

    ActiveSupport::SecurityUtils.secure_compare(sign(body, timestamp), signature.to_s)
  end
end
