module ActivityPubResponse
  private

  def activity_pub_request?
    request.headers["Accept"].to_s.split(",").any? do |range|
      media, *options = range.split(";").map(&:strip)
      next false if options.any? { |option| option.start_with?("q=") && option.delete_prefix("q=").to_f.zero? }

      media == ActivityPub::Documents::MEDIA_TYPE ||
        (media == "application/ld+json" && options.any? do |option|
          option == "profile=\"#{ActivityPub::Documents::CONTEXT}\"" || option == "profile=#{ActivityPub::Documents::CONTEXT}"
        end)
    end
  end

  def render_activity_pub(document)
    render json: document, content_type: ActivityPub::Documents::MEDIA_TYPE
  end
end
