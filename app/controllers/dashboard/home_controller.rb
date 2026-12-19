class Dashboard::HomeController < Dashboard::ApplicationController
  def home
    if current_user.authorized_projects.exists?
      @projects = filtered_projects(current_user.authorized_projects).page(params[:page]).per(20)
      @filters = project_filter_params
      render 'dashboard/projects/index'
    else
      @username = current_user.name
    end
  end
end
