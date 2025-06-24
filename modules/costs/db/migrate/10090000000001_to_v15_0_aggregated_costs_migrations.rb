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
class ToV150AggregatedCostsMigrations < ActiveRecord::Migration[8.0]
  MIGRATION_FILES = %w[
    20180323133404_to_v710_aggregated_costs_migrations
    20200327074416_rename_fixed_version_in_cost_query
    20200807083952_rename_time_and_cost_module
    20210726065912_rename_cost_object_type
    20230622074222_add_ongoing_to_time_entry
    20250219103939_make_time_entry_comment_text_field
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

      change_table :time_entries do |t|
        t.decimal :overridden_costs, precision: 15, scale: 4
        t.decimal :costs,            precision: 15, scale: 4
        t.bigint :rate_id
        t.boolean :ongoing, null: false, default: false, index: true

        t.index %i[user_id ongoing], unique: true, where: "ongoing = true"
      end

      add_column :time_entry_journals, :overridden_costs, :decimal, precision: 15, scale: 2, null: true
      add_column :time_entry_journals, :costs, :decimal, precision: 15, scale: 2, null: true
      add_column :time_entry_journals, :rate_id, :bigint

      TimeEntry.reset_column_information
    end
  end

  def down
    drop_table :cost_entries
    drop_table :cost_types
    drop_table :rates

    change_table :time_entries do |t|
      t.remove_column :overridden_costs
      t.remove_column :costs
      t.remove_column :rate_id
    end

    remove_column :time_entry_journals, :overridden_costs
    remove_column :time_entry_journals, :costs
    remove_column :time_entry_journals, :rate_id

    TimeEntry.reset_column_information
  end

  def migrations
    MIGRATION_FILES.map do |m|
      m.gsub(/_.*\z/, "")
    end
  end
end
