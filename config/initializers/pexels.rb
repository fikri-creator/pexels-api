# frozen_string_literal: true

# Loads Pexels credentials once at boot so the rest of the app can use
# PexelsClient.api_key without re-decrypting credentials per request.
#
# We support three sources (in this order) so the app works locally without
# touching production secrets:
#
#   1. ENV["PEXELS_API_KEY"] (handy for `rails runner` smoke tests)
#   2. Rails encrypted credentials (`bin/rails credentials:edit`,
#      under the top-level `pexels:` key)
#
# Both are read once at boot time and cached in this constant.
#
module PexelsConfig
  KEY_FROM_ENV   = ENV["PEXELS_API_KEY"].to_s.strip
  KEY_FROM_CREDS = begin
    if Rails.application.credentials.respond_to?(:pexels)
      val = Rails.application.credentials.pexels[:api_key]
      val.is_a?(String) ? val.strip : nil
    end
  rescue
    nil
  end

  API_KEY = KEY_FROM_ENV.empty? ? KEY_FROM_CREDS.to_s : KEY_FROM_ENV

  def self.api_key
    API_KEY
  end
end
