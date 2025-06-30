#-- copyright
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
#++

require Rails.root.join("db/migrate/migration_utils/migration_squasher").to_s
# This migration aggregates the migrations detailed in MIGRATION_FILES
class AggregatedBacklogsMigrations < ActiveRecord::Migration[8.0]
  MIGRATION_FILES = %w[
    20180323151208_to_v710_aggregated_backlogs_migrations
    20230717104700_drop_export_card_configurations
  ].freeze

  def up # rubocop:disable Metrics/AbcSize
    Migration::MigrationSquasher.squash(migrations) do
      create_table :version_settings do |t|
        t.bigint :project_id
        t.bigint :version_id
        t.integer :display
        t.timestamps precision: nil, null: false

        t.index %i[project_id version_id],
                name: "index_version_settings_on_project_id_and_version_id"
      end

      create_table :done_statuses_for_project, id: false do |t|
        t.bigint :project_id
        t.bigint :status_id
      end

      add_column :work_packages, :position, :integer
      add_column :work_packages, :story_points, :integer
      add_column :work_packages, :remaining_hours, :float

      add_column :work_package_journals, :story_points, :integer
      add_column :work_package_journals, :remaining_hours, :float

      add_index :work_package_journals,
                %i[version_id
                   status_id
                   project_id
                   type_id],
                name: "work_package_journal_on_burndown_attributes"
    end
  end

  def down
    drop_table :version_settings
    drop_table :done_statuses_for_project

    remove_column :work_packages, :position
    remove_column :work_packages, :story_points
    remove_column :work_packages, :remaining_hours

    remove_column :work_package_journals, :story_points
    remove_column :work_package_journals, :remaining_hours

    remove_index :work_package_journals,
                 name: "work_package_journal_on_burndown_attributes"
  end

  private

  def migrations
    MIGRATION_FILES.map do |m|
      m.gsub(/_.*\z/, "")
    end
  end
end
