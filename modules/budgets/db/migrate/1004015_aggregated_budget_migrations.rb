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
class AggregatedBudgetMigrations < ActiveRecord::Migration[8.0]
  MIGRATION_FILES = %w[
    20200807083950_keep_enabled_module
    20200810152654_rename_cost_object_to_budget
  ].freeze

  def up # rubocop:disable Metrics/AbcSize
    Migration::MigrationSquasher.squash(migrations) do
      create_table :budgets do |t|
        t.bigint :project_id, null: false
        t.bigint :author_id, null: false
        t.string :subject, null: false
        t.text :description, null: false
        t.date :fixed_date, null: false
        t.timestamps precision: nil, null: true

        t.index %i[project_id updated_at]
      end

      create_table :budget_journals do |t|
        t.bigint :project_id,  null: false
        t.bigint :author_id,   null: false
        t.string :subject, null: false
        t.text :description
        t.date :fixed_date, null: false
      end

      create_table :labor_budget_items do |t|
        t.bigint :budget_id, null: false
        t.float :hours, null: false
        t.bigint :user_id
        t.string :comments, default: "", null: false
        t.decimal :amount, precision: 15, scale: 4
      end

      create_table :material_budget_items do |t|
        t.bigint :budget_id, null: false
        t.float :units, null: false
        t.bigint :cost_type_id
        t.string :comments, default: "", null: false
        t.decimal :amount, precision: 15, scale: 4
      end

      add_column :work_packages, :budget_id, :integer
      add_column :work_package_journals, :budget_id, :integer, null: true
    end
  end

  def down
    drop_table :budgets
    drop_table :budgets_journals
    drop_table :labor_budget_items
    drop_table :material_budget_items

    remove_column :work_packages, :budget_id
    remove_column :work_package_journals, :budget_id
  end

  private

  def migrations
    MIGRATION_FILES.map do |m|
      m.gsub(/_.*\z/, "")
    end
  end
end
