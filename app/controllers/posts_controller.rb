class PostsController < ApplicationController
  include ActivityPubResponse
  before_action :authenticate_user!, only: :create

  def index
    @post = Post.new
    load_timeline
  end

  def show
    @post = Post.find_by!(public_id: params[:public_id])
    response.headers["Vary"] = "Accept"
    render_activity_pub(ActivityPub::Documents.note(@post)) if activity_pub_request?
  end

  def create
    @post = current_user.posts.build(params.expect(post: [ :body ]))
    if @post.save
      redirect_to post_path(@post), status: :see_other, notice: "Post published."
    else
      load_timeline
      render :index, status: :unprocessable_content
    end
  end

  private

  def load_timeline
    @posts = Post.recent.includes(:user).limit(30)
  end
end
