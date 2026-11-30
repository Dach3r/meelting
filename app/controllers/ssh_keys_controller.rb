class SshKeysController < ApplicationController
  layout "settings"

  before_action { @section = "ssh_keys" }
  before_action { @back_url = url_from(params[:back_url]) }

  def index
    @ssh_keys = Current.user.ssh_keys.order(created_at: :desc)
  end

  def new
    @ssh_key = Current.user.ssh_keys.new
  end

  def create
    @ssh_key = Current.user.ssh_keys.new(params.expect(ssh_key: %i[name public_key]))
    if @ssh_key.save
      redirect_to ssh_keys_path(back_url: @back_url), notice: t(".added"), status: :see_other
    else
      render_errors
    end
  rescue ActiveRecord::RecordNotUnique
    @ssh_key.errors.add(:fingerprint, :taken)
    render_errors
  end

  def destroy
    Current.user.ssh_keys.find(params[:id]).destroy!
    redirect_to ssh_keys_path, notice: t(".revoked"), status: :see_other
  end

  private

  def render_errors
    @ssh_key.public_key = nil if @ssh_key.errors[:public_key].any?
    render :new, status: :unprocessable_entity
  end
end
