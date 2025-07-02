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
class AggregatedMeetingMigrations < ActiveRecord::Migration[8.0]
  MIGRATION_FILES = %w[
    20180323135408_to_v710_aggregated_meeting_migrations
    20230816141222_create_meeting_agenda_items
    20230823113310_add_work_package_to_meeting_agenda_items
    20230829122717_add_state_to_meetings
    20230911102918_add_type_to_meeting
    20230918135247_change_meeting_agenda_item_description_to_notes
    20231003151656_create_meeting_agenda_item_journals
    20231012124745_add_item_type_to_meeting_agenda_items
    20231013114720_add_item_type_to_meeting_agenda_item_journal
    20231119192222_add_locking_to_meeting
    20240313102951_add_presenter_to_meeting
    20240405131352_create_meeting_sections
    20240408161233_add_state_to_meeting_journal
    20240418110249_set_author_as_presenter
    20240426073948_create_recurring_meetings
    20240516102219_fix_untitled_meetings
    20231020154219_add_trgm_index_to_meeting_agenda_item_notes
    20231025144701_migrate_agenda_item_permissions
  ].freeze

  def up # rubocop:disable Metrics/AbcSize
    Migration::MigrationSquasher.squash(migrations) do
      create_table :meeting_contents do |t|
        t.string :type
        t.bigint :meeting_id
        t.bigint :author_id
        t.text :text
        t.integer :lock_version
        t.timestamps precision: nil, null: false
        t.boolean :locked, default: false
      end

      create_table :meeting_participants do |t|
        t.bigint :user_id
        t.bigint :meeting_id
        t.string :email
        t.string :name
        t.boolean :invited
        t.boolean :attended
        t.timestamps precision: nil, null: false
      end

      create_table :recurring_meetings do |t|
        t.datetime :start_time
        t.date :end_date, null: true
        t.text :title
        t.integer :frequency, default: 0, null: false
        t.integer :end_after, default: 0, null: false
        t.integer :iterations, null: true
        t.belongs_to :project, foreign_key: true, index: true
        t.belongs_to :author, foreign_key: { to_table: :users }

        t.timestamps
      end

      create_table :meetings do |t|
        t.string :title
        t.bigint :author_id
        t.bigint :project_id
        t.string :location
        t.datetime :start_time, precision: nil
        t.float :duration
        t.timestamps precision: nil, null: false
        t.integer :state, default: 0, null: false
        t.integer :lock_version, default: 0, null: false
        t.string :type, default: "Meeting", null: false
        t.references :recurring_meeting, index: true
        t.boolean :template, default: false, null: false

        t.index %i[project_id updated_at]
      end

      create_table :meeting_journals do |t|
        t.string :title
        t.bigint :author_id
        t.bigint :project_id
        t.string :location
        t.datetime :start_time, precision: nil
        t.float :duration
        t.integer :state, default: 0, null: false
      end

      create_table :meeting_content_journals do |t|
        t.bigint :meeting_id
        t.bigint :author_id
        t.text :text
        t.boolean :locked
      end

      create_table :meeting_sections do |t|
        t.integer :position
        t.string :title
        t.references :meeting, null: false, foreign_key: true

        t.timestamps
      end

      create_table :meeting_agenda_items do |t|
        t.references :meeting, foreign_key: true
        t.references :author, foreign_key: { to_table: :users }
        t.string :title
        t.text :notes
        t.integer :position
        t.integer :duration_in_minutes
        t.timestamp :start_time, precision: nil
        t.timestamp :end_time, precision: nil
        t.timestamp :created_at, precision: nil, null: false
        t.timestamp :updated_at, precision: nil, null: false
        t.references :work_package, index: true
        t.integer :item_type, default: 0, limit: 1
        t.integer :lock_version, default: 0, null: false
        t.references :presenter, foreign_key: { to_table: :users }, index: true
        t.references :meeting_section

        t.index :notes, using: "gin", opclass: :gin_trgm_ops
      end

      create_table :meeting_agenda_item_journals do |t|
        t.integer :journal_id
        t.integer :agenda_item_id
        t.integer :author_id
        t.string :title
        t.text :notes
        t.integer :position
        t.integer :duration_in_minutes
        t.datetime :start_time
        t.datetime :end_time
        t.integer :work_package_id
        t.integer :item_type, limit: 1
        t.references :presenter, foreign_key: { to_table: :users }, index: true
      end
    end
  end

  def down
    drop_table :meeting_contents
    drop_table :meeting_participants
    drop_table :meetings
    drop_table :recurring_meetings
    drop_table :meeting_journals
    drop_table :meeting_content_journals
    drop_table :meeting_agenda_items
    drop_table :meeting_agenda_item_journals
    drop_table :meeting_sections
  end

  private

  def migrations
    MIGRATION_FILES.map do |m|
      m.gsub(/_.*\z/, "")
    end
  end
end
