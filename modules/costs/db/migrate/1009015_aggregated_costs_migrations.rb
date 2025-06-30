# frozen_string_literal: true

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
class AggregatedCostsMigrations < ActiveRecord::Migration[8.0]
  MIGRATION_FILES = %w[
    20180323133404_to_v710_aggregated_costs_migrations
    20200327074416_rename_fixed_version_in_cost_query
    20200807083952_rename_time_and_cost_module
    20210726065912_rename_cost_object_type
    20201001184404_rename_timestamp_on_time_and_cost_entry
    20220608213712_add_logged_by_id_to_time_entries
    20220707192304_backfill_time_entries_with_logged_by_id
    20220815072420_add_logged_by_to_time_entries_journals
    20221018160449_add_logged_by_to_cost_entries
    20230622074222_add_ongoing_to_time_entry
  ].freeze

  def up # rubocop:disable Metrics/AbcSize
    Migration::MigrationSquasher.squash(migrations) do
      create_table :cost_entries do |t|
        t.bigint :user_id, null: false
        t.bigint :project_id, null: false
        t.bigint :work_package_id, null: false
        t.bigint :cost_type_id, null: false
        t.float :units, null: false
        t.date :spent_on, null: false
        t.timestamps precision: nil, default: -> { "CURRENT_TIMESTAMP" }
        t.string :comments, null: false
        t.boolean :blocked, default: false, null: false
        t.decimal :overridden_costs, precision: 15, scale: 4
        t.decimal :costs,            precision: 15, scale: 4
        t.bigint :rate_id
        t.integer :tyear, null: false
        t.integer :tmonth, null: false
        t.integer :tweek, null: false
        t.references :logged_by, foreign_key: { to_table: :users }, index: true
      end

      create_table :cost_types do |t|
        t.string :name, null: false
        t.string :unit, null: false
        t.string :unit_plural, null: false
        t.boolean :default, default: false, null: false
        t.datetime :deleted_at, precision: nil
      end

      create_table :rates do |t|
        t.date :valid_from, null: false
        t.decimal :rate, precision: 15, scale: 4, null: false
        t.string :type, null: false
        t.bigint :project_id
        t.bigint :user_id
        t.bigint :cost_type_id
      end

      create_table :time_entries do |t|
        t.bigint :project_id, null: false
        t.bigint :user_id, null: false
        t.belongs_to :work_package, index: false
        t.float :hours, null: true
        t.string :comments
        t.bigint :activity_id, null: true
        t.date :spent_on, null: false
        t.integer :tyear, null: false
        t.integer :tmonth, null: false
        t.integer :tweek, null: false
        t.timestamps precision: nil, default: -> { "CURRENT_TIMESTAMP" }
        t.decimal :overridden_costs, precision: 15, scale: 4
        t.decimal :costs,            precision: 15, scale: 4
        t.bigint :rate_id
        t.references :logged_by, foreign_key: { to_table: :users }, index: true, null: false
        t.boolean :ongoing, null: false, default: false, index: true

        t.index :activity_id, name: "index_time_entries_on_activity_id"
        t.index :created_at, name: "index_time_entries_on_created_at"
        t.index :work_package_id, name: "time_entries_issue_id" # issue_id for backwards compatibility
        t.index :project_id, name: "time_entries_project_id"
        t.index :user_id, name: "index_time_entries_on_user_id"
        t.index %i[project_id updated_at]
        t.index %i[user_id ongoing], unique: true, where: "ongoing = true"
      end

      create_table :time_entry_journals do |t|
        t.bigint :project_id, null: false, index: true
        t.bigint :user_id, null: false
        t.bigint :work_package_id
        t.float :hours, null: true
        t.text :comments
        t.bigint :activity_id, null: true
        t.date :spent_on, null: false
        t.integer :tyear, null: false
        t.integer :tmonth, null: false
        t.integer :tweek, null: false
        t.decimal :overridden_costs, precision: 15, scale: 2, null: true
        t.decimal :costs, precision: 15, scale: 2, null: true
        t.bigint :rate_id
        t.references :logged_by, foreign_key: { to_table: :users }, index: true, null: false
      end

      create_table :time_entry_activities_projects do |t|
        t.references :activity, null: false, foreign_key: { to_table: :enumerations }, index: true
        t.references :project, null: false, foreign_key: true, index: true
        t.boolean :active, default: true, index: true

        t.index %i[project_id activity_id],
                unique: true,
                name: "index_teap_on_project_id_and_activity_id"
      end

      TimeEntry.reset_column_information
    end
  end

  def down
    drop_table :cost_entries
    drop_table :cost_types
    drop_table :rates
    drop_table :time_entries
    drop_table :time_entry_journals
    drop_table :time_entry_activities_projects

    TimeEntry.reset_column_information
  end

  def migrations
    MIGRATION_FILES.map do |m|
      m.gsub(/_.*\z/, "")
    end
  end
end
