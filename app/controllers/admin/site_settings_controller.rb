class Admin::SiteSettingsController < Admin::BaseController
  before_action :ensure_admin!

  def edit
    @settings = Site::Settings.instance
  end

  def update
    @settings = Site::Settings.instance

    if @settings.update(site_settings_params)
      redirect_to edit_admin_site_settings_path, notice: "Site settings were successfully updated."
    else
      render :edit, status: :unprocessable_entity
    end
  end

  private
  def site_settings_params
    params.require(:site_settings).permit(:maintenance_banner_enabled, :maintenance_banner_minutes, :forum_enabled, :messages_enabled)
  end
end
