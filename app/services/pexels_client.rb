# frozen_string_literal: true

require "httparty"

# Thin client for the Pexels API (https://www.pexels.com/api/documentation/).
#
# Authentication: every request carries the API key in the Authorization
# header. The key is read from Rails encrypted credentials (key:
# `pexels.api_key`) or from the `PEXELS_API_KEY` env var (whichever is set
# first; see `config/initializers/pexels.rb`).
#
# Returned payloads are parsed JSON Hashes with string keys — see the Pexels
# docs for the shape of `photos`, `videos`, and `collections` resources.
#
class PexelsClient
  include HTTParty

  BASE_URI = "https://api.pexels.com"

  # Custom error so controllers can rescue a single class regardless of what
  # HTTParty raised underneath (timeout, non-2xx response, malformed JSON).
  class Error < StandardError; end

  # Override HTTParty's base_uri so we don't have to repeat the host on every
  # call.
  base_uri BASE_URI

  # Default headers. `Authorization` is re-applied per request because
  # `api_key` is loaded at boot time (not class-eval time) — by the time we
  # call PexelsClient.new, the initializer has already loaded it.
  headers "User-Agent"        => "odin-pexels-api/1.0",
          "Accept"            => "application/json",
          "Accept-Encoding"   => "gzip, deflate"

  # ----------------------------------------------------------------------------
  # Configuration
  # ----------------------------------------------------------------------------

  class << self
    # Returns the Pexels API key, or raises if it's missing. Reading the
    # credentials at call-time (rather than at load time) lets `rails
    # credentials:edit` updates be picked up by an app restart.
    def api_key
      key = PexelsConfig.api_key.to_s
      raise Error, "Pexels API key is not configured. " \
                   "Set ENV['PEXELS_API_KEY'] or add it to Rails credentials " \
                   "under `pexels.api_key`." if key.empty?

      key
    end
  end

  # ----------------------------------------------------------------------------
  # Public API
  # ----------------------------------------------------------------------------

  # Search Pexels photos. `query` is a free-text term; options are passed as
  # query parameters (per_page, page, orientation, size, color, locale).
  #
  # @param query [String]
  # @param options [Hash] forwarded as query params
  # @return [Hash] parsed JSON with `photos`, `page`, `per_page`, `total_results`.
  def self.search_photos(query, **options)
    get("/v1/search", query: options.merge(query: query))
  end

  # Curated / popular photos. Options are the same paging/filter params as
  # `#search_photos` minus the query.
  def self.curated_photos(**options)
    get("/v1/curated", query: options)
  end

  # A single photo by ID.
  def self.get_photo(id)
    get("/v1/photos/#{id}")
  end

  # A single video by ID.
  def self.get_video(id)
    get("/v1/videos/#{id}")
  end

  # Search videos. Same options as the photo search.
  def self.search_videos(query, **options)
    get("/videos/search", query: options.merge(query: query))
  end

  # Popular videos.
  def self.popular_videos(**options)
    get("/videos/popular", query: options)
  end

  # The whole point of this lesson: return the photos contained in one of
  # your Pexels collections, by collection ID (the short slug in the
  # collection URL, e.g. "adkmjqz").
  #
  # Wraps the documented `GET /v1/collections/:id` endpoint.
  #
  # @param collection_id [String] the short ID from
  #   https://www.pexels.com/collections/collectionTitle-collectionIDhere/
  # @param type [String] either `"photos"` (default) or `"videos"`.
  # @param options [Hash] paging params (`per_page`, `page`).
  # @return [Hash] parsed JSON. The `media` array contains `src` hashes for
  #   photos (original, large2x, large, medium, small, portrait, landscape,
  #   tiny) and `video_files` / `video_pictures` for videos.
  def self.collection_media(collection_id, type: "photos", **options)
    unless %w[photos videos].include?(type.to_s)
      raise ArgumentError, "type must be 'photos' or 'videos', got #{type.inspect}"
    end

    get("/v1/collections/#{collection_id}", query: options.merge(type: type))
  end

  # Convenience: fetch just the photos array from a collection.
  def self.collection_photos(collection_id, **options)
    collection_media(collection_id, type: "photos", **options)
  end

  # ----------------------------------------------------------------------------
  # Internals
  # ----------------------------------------------------------------------------

  # Wrap HTTParty's `get` so we can:
  #   * inject the Authorization header on every call
  #   * convert non-2xx responses and network errors into PexelsClient::Error
  #   * return the parsed JSON body rather than an HTTParty Response object
  #
  # HTTParty's `format: :json` makes it parse JSON for us; `options` is the
  # full HTTParty options hash (query:, headers:, etc.).
  def self.get(path, options = {})
    response = super(
      path,
      options.merge(
        headers: {
          "Authorization" => api_key
        },
        format: :json
      )
    )

    if response.success?
      response.parsed_response || {}
    else
      msg = "Pexels API #{path} failed: HTTP #{response.code} #{response.message}"
      raise Error, "#{msg} — body: #{response.body.to_s.truncate(300)}"
    end
  rescue HTTParty::Error, Net::OpenTimeout, Net::ReadTimeout, SocketError => e
    raise Error, "Pexels API request failed: #{e.class}: #{e.message}"
  end
end
