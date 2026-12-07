# The shared demo account (User#demo?) can try the app, but not change what the
# next visitor needs: its password, email or profile, deleting the account, its
# cat, food bag or many records at once, handing the household on, inviting,
# signing others out, or tying its own Google, LINE or Drive to it.
# A controller lists those actions with `protect_demo_account only: ...`.
module DemoAccountGuard
  extend ActiveSupport::Concern

  class_methods do
    def protect_demo_account(**options)
      before_action :refuse_demo_account_change, **options
    end
  end

  private

  def refuse_demo_account_change
    return unless authenticated? && Current.user&.demo?

    message = t("demo_account.not_allowed")
    if request.format.json?
      render_json_error(message, status: :forbidden)
    else
      redirect_back_or_to root_path, alert: message, status: :see_other
    end
  end
end
