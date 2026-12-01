class ProfilesController < ApplicationController
  include ActivityPubResponse
  def show
    @user = User.find_by!(username: params[:username])
    response.headers["Vary"] = "Accept"
    return render_activity_pub(ActivityPub::Documents.actor(@user)) if activity_pub_request?
    @posts = @user.posts.recent.limit(30)
  end
end
