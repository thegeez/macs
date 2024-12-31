defmodule MacsWeb.Router do
  use MacsWeb, :router

  import MacsWeb.UserAuth, only: [fetch_current_user: 2,
                                  redirect_if_user_is_authenticated: 2,
                                  require_authenticated_user: 2,
                                  require_master_user: 2,
                                  api_require_authenticated_user: 2]
  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, {MacsWeb.LayoutView, :root}
    plug :protect_from_forgery
    plug :put_secure_browser_headers
    plug :fetch_current_user
  end

  pipeline :api do
    plug :accepts, ["json"]
    plug :fetch_session
    plug :fetch_current_user
  end

  scope "/", MacsWeb do
    pipe_through :browser

    get "/", PageController, :index_wall

    get "/calendar", PageController, :index

    get "/t/*tags_join", PageController, :index

  end

  # Other scopes may use custom stacks.
  # scope "/api", MacsWeb do
  #   pipe_through :api
  # end

  # Enables LiveDashboard only for development
  #
  # If you want to use the LiveDashboard in production, you should put
  # it behind authentication and allow only admins to access it.
  # If your application does not have an admins-only section yet,
  # you can use Plug.BasicAuth to set up some basic authentication
  # as long as you are also using SSL (which you should anyway).
  if Mix.env() in [:dev, :test] do
    import Phoenix.LiveDashboard.Router

    scope "/" do
      pipe_through :browser

      live_dashboard "/dashboard", metrics: MacsWeb.Telemetry
    end
  end

  # Enables the Swoosh mailbox preview in development.
  #
  # Note that preview only shows emails that were sent by the same
  # node running the Phoenix server.
  if Mix.env() == :dev do
    scope "/dev" do
      pipe_through :browser

      forward "/mailbox", Plug.Swoosh.MailboxPreview
    end
  end

  ## Authentication routes

  scope "/", MacsWeb do
    pipe_through [:browser, :redirect_if_user_is_authenticated]

    get "/users/register", UserRegistrationController, :new
    post "/users/register", UserRegistrationController, :create
    get "/users/log_in", UserSessionController, :new
    post "/users/log_in", UserSessionController, :create
    get "/users/reset_password", UserResetPasswordController, :new
    post "/users/reset_password", UserResetPasswordController, :create
    get "/users/reset_password/:token", UserResetPasswordController, :edit
    put "/users/reset_password/:token", UserResetPasswordController, :update
  end

  scope "/", MacsWeb do
    pipe_through [:browser, :require_authenticated_user]

    get "/users/settings", UserSettingsController, :edit
    put "/users/settings", UserSettingsController, :update
    get "/users/settings/confirm_email/:token", UserSettingsController, :confirm_email

    get "/users/notifications", UserNotificationsController, :show
    post "/users/notifications/mark-all-read", UserNotificationsController, :mark_all_read
    post "/users/notifications/:notification_id/mark-read", UserNotificationsController, :mark_read
    post "/users/notifications/:notification_id/markunread", UserNotificationsController, :mark_unread
    # a get to be able to click link and open in new tab
    get "/users/notifications/:notification_id/view-mark-read", UserNotificationsController, :view_mark_read

    
    get "/private_check", UserSettingsController, :private_check
  end

  scope "/", MacsWeb do
    pipe_through [:browser]

    delete "/users/log_out", UserSessionController, :delete
    get "/users/confirm", UserConfirmationController, :new
    post "/users/confirm", UserConfirmationController, :create
    get "/users/confirm/:token", UserConfirmationController, :edit
    post "/users/confirm/:token", UserConfirmationController, :update

    get "/users/uploads", UploadController, :index
    get "/users/uploads/center", UploadController, :center
    get "/users/uploads/center_reload", UploadController, :center_reload
    
    delete "/users/uploads/:image_id", UploadController, :delete
    
    # this for success_action_redirect in XMLHttpRequest from redirect after post form
    get "/upload/:username/upload_success", UploadController, :upload_success
    options "/upload/:username/upload_success", UploadController, :upload_success_cors_options

  end

  scope "/u", MacsWeb do
    pipe_through [:browser]

    get "/:username", ProfileController, :show
    delete "/:username", ProfileController, :purge_user

    get "/:username/t/*tags_join", ProfileController, :show
    
    get "/:username/activity", ProfileController, :show_activity
  end

  scope "/e", MacsWeb do
    pipe_through [:browser]

    get "/new-event", EventController, :new_event
    post "/new-event", EventController, :create_event
    get "/new-event-from/:event_slug", EventController, :new_event_from_existing
    put "/new-event-from/:event_slug", EventController, :create_event_from_existing

    get "/:event_slug", EventController, :show
    get "/:event_slug/edit", EventController, :edit
    put "/:event_slug/edit", EventController, :update
    delete "/:event_slug/delete", EventController, :delete

    post "/:event_slug/attend", EventController, :hx_attend_event


    get "/:event_slug/attendees", EventController, :hx_show_attendees
  end

  # scope "/forum", MacsWeb do
  #   pipe_through [:browser]

  #   get "/", ForumController, :index
  #   get "/category/:category_id", ForumController, :show_redirect_slug
  #   get "/category/:category_id/new-topic", ForumController, :new_topic
  #   post "/category/:category_id/new-topic", ForumController, :create_topic
  #   get "/category/:category_id/:category_slug", ForumController, :show
    

  #   post "/topics", TopicController, :create
  #   get "/topics/:topic_id", TopicController, :show_redirect_slug

  #   get "/topics/:topic_id/edit", TopicController, :edit
  #   put "/topics/:topic_id/edit", TopicController, :update

  #   get "/topics/:topic_id/:topic_slug", TopicController, :show

  # end

  scope "/postings", MacsWeb do
    pipe_through [:browser]

    get "/posts/:post_id", PostController, :show
    delete "/posts/:post_id", PostController, :delete
    get "/posts/:post_id/edit", PostController, :edit
    put "/posts/:post_id/edit", PostController, :update
    get "/posts/:post_id/locate", PostController, :locate

    get "/posts/:parent_post_id/new-reply", PostController, :new_reply
    post "/posts/:parent_post_id/new-reply", PostController, :create_reply

    # renders errors on the same url, so need to be the same as :show_post_tree
    post "/post_tree/:post_tree_id", PostController, :create_root_post

    get "/post_tree/:post_tree_id", PostController, :show_post_tree
  end

  scope "/report", MacsWeb do
    pipe_through [:browser, :require_authenticated_user]

    post "/create/:report_object_type/:report_object_id", ReportController, :create_report
  end

  scope "/newsletter", MacsWeb do
    pipe_through [:browser]

    post "/signup", NewsletterController, :signup
  end
  
  scope "/admin", MacsWeb do
    pipe_through [:browser, :require_master_user]

    get "/", AdminController, :show

    post "/rename-tag", AdminController, :rename_tag

    post "/newsletter-subscriber-count", AdminController, :newsletter_subscriber_count
    
    get "/reports", AdminController, :show_reports
    post "/reports/:report_id/mark-handled", AdminController, :mark_handled
    post "/reports/:report_id/mark-unhandled", AdminController, :mark_unhandled
    post "/reports/:report_id/delete-post-mark-handled", AdminController, :delete_post_mark_handled
    post "/reports/:report_id/undelete-post", AdminController, :undelete_post
    post "/reports/:report_id/block-user-mark-handled", AdminController, :block_user_mark_handled
    post "/reports/:report_id/unblock-user", AdminController, :unblock_user
    post "/reports/:report_id/hide-event-mark-handled", AdminController, :hide_event_mark_handled
    post "/reports/:report_id/unhide-event", AdminController, :unhide_event


    get "/flyer", AdminController, :flyer
  end

  scope "/api", MacsWeb do
    pipe_through [:api, :api_require_authenticated_user]
    get "/mention_autocomplete", ForumController, :mention_autocomplete

    post "/md_preview", ForumController, :markdown_preview

    get "/tags_autocomplete", EventController, :tags_autocomplete
  end


  scope "/collect", MacsWeb do
    pipe_through :browser

    get "/", CollectController, :index

  end

end
