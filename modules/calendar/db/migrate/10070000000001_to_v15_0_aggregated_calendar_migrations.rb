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
class ToV150AggregatedCalendarMigrations < ActiveRecord::Migration[8.0]
  MIGRATION_FILES = %w[
    20230421154500_ical_token_query_assignment
    20230502094813_add_name_to_ical_tokens
    20230607101213_populate_share_calendar_role_permission
  ].freeze

  def up
    Migration::MigrationSquasher.squash(migrations) do
      create_table :ical_token_query_assignments do |t|
        t.references :ical_token, foreign_key: { to_table: :tokens, on_delete: :cascade }
        t.references :query, foreign_key: { on_delete: :cascade }
        t.timestamps
        t.string :name, null: false, default: nil
      end
    end
  end

  def down
    drop_table :ical_token_query_assignments
  end

  def migrations
    MIGRATION_FILES.map do |m|
      m.gsub(/_.*\z/, "")
    end
  end
end
