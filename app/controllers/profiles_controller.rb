class ProfilesController < ApplicationController
  def show
    @user = User.find_by!(username: params[:username])
    @posts = @user.posts.recent.limit(30)
  end
end
