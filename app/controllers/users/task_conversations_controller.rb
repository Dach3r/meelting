module Users
  class TaskConversationsController < ApplicationController
    include TaskOwnerScoped
    include TaskListing

    def index
      @task = find_task(params[:user_task_id])
      @selected_task = @task
      load_task_list
    end
  end
end
