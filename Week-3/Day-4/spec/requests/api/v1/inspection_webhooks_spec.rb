require "rails_helper"

RSpec.describe "POST /api/v1/webhooks/inspections", type: :request do
  let(:body) { { event_id: "evt_1", car_id: 1, result: "pass", score: 90, inspected_at: "2026-12-01T10:00:00Z" }.to_json }
  let(:timestamp) { Time.current.to_i.to_s }
  let(:signature) { WebhookSignature.sign(body, timestamp) }

  def post_webhook(body, timestamp:, signature:)
    headers = { "CONTENT_TYPE" => "application/json", "X-Webhook-Timestamp" => timestamp, "X-Webhook-Signature" => signature }.compact
    post "/api/v1/webhooks/inspections", params: body, headers: headers
  end

  context "with a valid signature" do
    it "answers 200 at once and queues the raw body" do
      expect { post_webhook(body, timestamp: timestamp, signature: signature) }
        .to have_enqueued_job(InspectionWebhookJob).with(body)

      expect(response).to have_http_status(:ok)
      expect(response.body).to be_empty
    end

    it "does no database work in the request" do
      queries = count_queries { post_webhook(body, timestamp: timestamp, signature: signature) }

      expect(queries).to eq(0)
    end
  end

  context "with a bad signature" do
    def expect_rejected
      expect(response).to have_http_status(:unauthorized)
      expect(response.parsed_body["error"]["message"]).to eq("Invalid signature")
    end

    it "rejects a signature made with the wrong secret" do
      wrong = WebhookSignature.sign(body, timestamp, secret: "not-the-secret")

      expect { post_webhook(body, timestamp: timestamp, signature: wrong) }.not_to have_enqueued_job
      expect_rejected
    end

    it "rejects a body that was changed after signing" do
      tampered = body.sub('"score":90', '"score":100')

      expect { post_webhook(tampered, timestamp: timestamp, signature: signature) }.not_to have_enqueued_job
      expect_rejected
    end

    it "rejects a request with no signature headers" do
      expect { post_webhook(body, timestamp: nil, signature: nil) }.not_to have_enqueued_job
      expect_rejected
    end

    it "rejects an old request replayed later" do
      old_timestamp = 10.minutes.ago.to_i.to_s
      old_signature = WebhookSignature.sign(body, old_timestamp)

      expect { post_webhook(body, timestamp: old_timestamp, signature: old_signature) }.not_to have_enqueued_job
      expect_rejected
    end
  end
end
