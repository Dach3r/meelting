class AddZoomToUsers < ActiveRecord::Migration[8.1]
  def change
    add_column :users, :zoom, :string, default: "100", null: false
    add_check_constraint :users, "zoom::text = ANY (ARRAY['80'::character varying, '90'::character varying, '100'::character varying, '110'::character varying, '120'::character varying]::text[])", name: "users_zoom_check"
  end
end
