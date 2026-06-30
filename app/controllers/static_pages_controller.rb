# frozen_string_literal: true

# Lesson requirement:
#
# > Build a basic StaticPagesController to display a home page with a basic
# > form. The form should just be a single text field which takes the ID for a
# > Pexel collection you have created. Once the form is submitted, the page
# > should refresh and display the photos from that collection.
#
# Implementation notes:
#
# * `home` renders the form.
# * `show` takes the collection id from params, calls PexelsClient, and
#   renders the gallery.
# * Errors from PexelsClient (missing API key, 4xx response) are caught and
#   surfaced via `flash[:alert]` instead of raising 500.
#
class StaticPagesController < ApplicationController
  def home
    # form-only page — no state to load
  end

  def show
    @collection_id = params[:collection_id].to_s.strip

    if @collection_id.empty?
      flash.now[:alert] = "Please enter a Pexels collection ID."
      return render :home, status: :unprocessable_entity
    end

    begin
      @photos = PexelsClient.collection_photos(@collection_id)
      # @photos["media"] is an array of photo hashes; each one has a `src`
      # hash with multiple sizes. We pluck the most useful URL out so the
      # view doesn't have to dig.
      @photo_urls = Array(@photos["media"]).map do |photo|
        (photo.is_a?(Hash) && photo.dig("src", "large")) || photo.dig("src", "original")
      end.compact
    rescue PexelsClient::Error => e
      flash.now[:alert] = e.message
      @photos = nil
      @photo_urls = []
      render :home, status: :unprocessable_entity
    end
  end
end
