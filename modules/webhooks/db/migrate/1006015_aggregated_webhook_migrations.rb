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
class AggregatedWebhookMigrations < ActiveRecord::Migration[8.0]
  MIGRATION_FILES = %w[
    20171218205557_add_webhooks
    20171219145752_create_webhook_logs
  ].freeze

  def up # rubocop:disable Metrics/AbcSize
    Migration::MigrationSquasher.squash(migrations) do
      create_table :webhooks_webhooks do |t|
        t.string :name
        t.text :url
        t.text :description, null: false
        t.string :secret, null: true
        t.boolean :enabled, null: false
        t.boolean :all_projects, null: false

        t.timestamps precision: nil
      end

      create_table :webhooks_events do |t|
        t.string :name
        t.references :webhooks_webhook, index: true, foreign_key: true
      end

      create_table :webhooks_projects do |t|
        t.references :project, index: true, foreign_key: true
        t.references :webhooks_webhook, index: true, foreign_key: true
      end

      create_table :webhooks_logs do |t|
        t.references :webhooks_webhook, foreign_key: { on_delete: :cascade }

        t.string :event_name
        t.string :url

        t.text :request_headers
        t.text :request_body

        t.integer :response_code
        t.text :response_headers
        t.text :response_body

        t.timestamps precision: nil
      end
    end
  end

  def down
    drop_table :webhooks_webhooks
    drop_table :webhooks_events
    drop_table :webhooks_projects
    drop_table :webhooks_logs
  end

  private

  def migrations
    MIGRATION_FILES.map do |m|
      m.gsub(/_.*\z/, "")
    end
  end
end
