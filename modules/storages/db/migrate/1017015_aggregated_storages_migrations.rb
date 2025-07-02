# frozen_string_literal: true

# -- copyright
# OpenProject is an open source project management software.
# Copyright (C) the OpenProject GmbH
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License version 3.
#
# OpenProject is a fork of ChiliProject, which is a fork of Redmine. The copyright follows:
# Copyright (C) 2006-2013 Jean-Philippe Lang
# Copyright (C) 2010-2013 the ChiliProject Team
#
# This program is free software; you can redistribute it and/or
# modify it under the terms of the GNU General Public License
# as published by the Free Software Foundation; either version 2
# of the License, or (at your option) any later version.
#
# This program is distributed in the hope that it will be useful,
# but WITHOUT ANY WARRANTY; without even the implied warranty of
# MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
# GNU General Public License for more details.
#
# You should have received a copy of the GNU General Public License
# along with this program; if not, write to the Free Software
# Foundation, Inc., 51 Franklin Street, Fifth Floor, Boston, MA  02110-1301, USA.
#
# See COPYRIGHT and LICENSE files for more details.
# ++

require Rails.root.join("db/migrate/migration_utils/migration_squasher").to_s
# This migration aggregates the migrations detailed in MIGRATION_FILES
class AggregatedStoragesMigrations < ActiveRecord::Migration[8.0]
  MIGRATION_FILES = %w[
    20220113144323_create_storage
    20220113144759_create_file_links
    20220121090847_create_projects_storages
    20220712165928_add_storages_permissions_to_roles
    20230123092649_make_containter_id_and_containter_type_optional_for_file_links
    20230321194150_add_project_folder_to_projects_storages
    20230420063148_add_provider_fields_to_storages
    20230420071113_migrate_storages_to_use_provider_type_as_sti_column
    20230512153303_change_storage_provider_fields_default
    20230517075214_add_automatic_to_project_folder_modes
    20230601082746_create_last_project_folders
    20230713144232_create_storages_file_link_journals
    20230721123022_remove_project_folder_mode_default
    20230802085026_rename_projects_storages_table
    20230824130730_remove_not_null_constraint_for_storage_host
    20231009135807_remove_renamed_cronjobs
    20231009135807_remove_renamed_cronjobs
    20231109080454_add_health_info_to_storages
    20231208143303_add_health_checked_at_to_storages
    20240405135016_update_access_management_of_configured_one_drive_storages
    20240610130953_rename_manage_storages_in_project_permission
    20230725165505_add_storage_name_to_storages_file_links_journals
    20230731153909_add_file_link_journals_to_existing_containers
  ].freeze

  def up # rubocop:disable Metrics/AbcSize
    Migration::MigrationSquasher.squash(migrations) do
      create_table :storages do |t|
        t.string :provider_type, null: false
        t.string :name, null: false, index: { unique: true }
        t.string :host, null: true, index: { unique: true }
        t.references :creator, null: false, index: true, foreign_key: { to_table: :users }
        t.timestamps precision: nil
        t.jsonb :provider_fields, null: false, default: {}
        t.string :health_status, null: false, default: "pending"
        t.datetime :health_changed_at, null: false, default: -> { "current_timestamp" }
        t.string :health_reason
        t.datetime :health_checked_at, null: false, default: -> { "current_timestamp" }

        t.check_constraint("health_status IN ('pending', 'healthy', 'unhealthy')",
                           name: "storages_health_status_check")
      end

      create_table :file_links do |t|
        t.references :storage, foreign_key: { on_delete: :cascade }
        t.references :creator,
                     null: false,
                     index: true,
                     foreign_key: { to_table: :users }
        t.bigint :container_id, null: true
        t.string :container_type, null: true

        t.string :origin_id
        t.string :origin_name
        t.string :origin_created_by_name
        t.string :origin_last_modified_by_name
        t.string :origin_mime_type
        t.datetime :origin_created_at, precision: nil
        t.datetime :origin_updated_at, precision: nil

        t.timestamps precision: nil

        # i.e. show all file links per WP.
        t.index %i[container_id container_type]
        # i.e. show all work packages per file.
        t.index %i[origin_id storage_id]
      end

      create_table :project_storages do |t|
        t.references :project, null: false, foreign_key: { on_delete: :cascade, name: "fk_rails_96ab713fe3" }
        t.references :storage, null: false, foreign_key: { on_delete: :cascade, name: "fk_rails_04546d7b88" }
        t.references :creator,
                     null: false,
                     index: true,
                     foreign_key: { to_table: :users, name: "fk_rails_acca00a591" }

        t.timestamps precision: nil
        t.string :project_folder_id
        t.string :project_folder_mode, null: false, default: nil

        t.index %i[project_id storage_id], unique: true

        t.check_constraint("project_folder_mode IN ('inactive', 'manual', 'automatic')",
                           name: "project_storages_project_folder_mode_check")
      end

      create_table :last_project_folders,
                   comment: "This table contains the last used project folder IDs for a project storage per mode." do |t|
        t.references :project_storage, null: false, foreign_key: { on_delete: :cascade, name: "fk_rails_73e1c678f1" }
        t.string :origin_folder_id
        t.string :mode, enum_type: :project_folder_modes, default: "inactive", null: false
        t.index %i[project_storage_id mode], unique: true
        t.timestamps

        t.check_constraint("mode IN ('inactive', 'manual', 'automatic')",
                           name: "last_project_folders_mode_check")
      end

      create_table :storages_file_links_journals do |t|
        t.belongs_to :journal, null: false, foreign_key: true
        t.belongs_to :file_link, null: false
        t.string :link_name, null: false
        t.string :storage_name
      end
    end
  end

  def down
    drop_table :storages
    drop_table :file_links
    drop_table :projects_storages
    drop_table :last_project_folders
  end

  private

  def migrations
    MIGRATION_FILES.map do |m|
      m.gsub(/_.*\z/, "")
    end
  end
end
