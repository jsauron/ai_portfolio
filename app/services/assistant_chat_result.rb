# frozen_string_literal: true

class AssistantChatResult
  attr_reader :reply, :session_ctx, :status, :http_status

  def initialize(reply:, session_ctx: nil, status:, http_status:)
    @reply       = reply.to_s
    @session_ctx = session_ctx
    @status      = status
    @http_status = http_status
    freeze
  end

  def self.ok(reply:, session_ctx:)
    new(reply: reply, session_ctx: session_ctx, status: :ok, http_status: 200)
  end

  def self.llm_unavailable(reply:, session_ctx: nil)
    new(reply: reply, session_ctx: session_ctx, status: :llm_unavailable, http_status: 200)
  end

  def self.rate_limited(reply:, session_ctx: nil)
    new(reply: reply, session_ctx: session_ctx, status: :rate_limited, http_status: 429)
  end

  def self.error(reply:)
    new(reply: reply, session_ctx: nil, status: :error, http_status: 502)
  end
end
