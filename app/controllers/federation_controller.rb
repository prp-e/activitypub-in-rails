class FederationController < ApplicationController
  include ActivityPubResponse

  PAGE_SIZE = 20

  def webfinger
    resource = params[:resource]
    return head :bad_request unless resource.is_a?(String)

    account = /\Aacct:([a-z0-9_]{1,30})@([^@]+)\z/i.match(resource)
    return head :not_found unless account && account[2].casecmp?(ActivityPub::Documents.authority)

    user = User.find_by!(username: account[1])
    id = ActivityPub::Documents.actor_id(user)
    render json: {
      subject: "acct:#{user.username}@#{ActivityPub::Documents.authority}",
      aliases: [ id ],
      links: [
        { rel: "self", type: ActivityPub::Documents::MEDIA_TYPE, href: id },
        { rel: "http://webfinger.net/rel/profile-page", type: "text/html", href: id }
      ]
    }, content_type: "application/jrd+json"
  end

  def outbox
    user = User.find_by!(username: params[:username])
    id = "#{ActivityPub::Documents.actor_id(user)}/outbox"
    base = { "@context" => ActivityPub::Documents::CONTEXT }
    posts = user.posts.recent
    count = posts.count

    if params[:page].nil?
      return render_activity_pub(base.merge(id: id, type: "OrderedCollection",
        totalItems: count, first: "#{id}?page=1", last: "#{id}?page=#{[ (count.to_f / PAGE_SIZE).ceil, 1 ].max}"))
    end

    page = Integer(params[:page].to_s, exception: false)
    return head :not_found unless page&.positive? && page <= [ (count.to_f / PAGE_SIZE).ceil, 1 ].max

    items = posts.offset((page - 1) * PAGE_SIZE).limit(PAGE_SIZE).map do |post|
      ActivityPub::Documents.create(post).except("@context")
    end
    document = base.merge(id: "#{id}?page=#{page}", type: "OrderedCollectionPage", partOf: id, orderedItems: items)
    document[:prev] = "#{id}?page=#{page - 1}" if page > 1
    document[:next] = "#{id}?page=#{page + 1}" if page * PAGE_SIZE < count
    render_activity_pub(document)
  end

  def followers
    user = User.find_by!(username: params[:username])
    count = user.activity_pub_followers.active.count
    render_activity_pub(
      "@context" => ActivityPub::Documents::CONTEXT,
      id: "#{ActivityPub::Documents.actor_id(user)}/followers",
      type: "OrderedCollection", totalItems: count
    )
  end

  def following
    render_empty_collection("following")
  end

  def activity
    render_activity_pub(ActivityPub::Documents.create(Post.find_by!(public_id: params[:public_id])))
  end

  private

  def render_empty_collection(name)
    user = User.find_by!(username: params[:username])
    render_activity_pub(
      "@context" => ActivityPub::Documents::CONTEXT,
      id: "#{ActivityPub::Documents.actor_id(user)}/#{name}",
      type: "OrderedCollection", totalItems: 0, orderedItems: []
    )
  end
end
