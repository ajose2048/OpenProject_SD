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
class AggregatedGithubMigrations < ActiveRecord::Migration[8.0]
  MIGRATION_FILES = %w[
    20210407110000_github_integration_models
    20230316080525_add_repository_html_url
    20240501083852_create_deploy_targets
    20240501093751_create_deploy_status_checks
    20240502081436_add_merge_commit_sha_to_github_pull_requests
  ].freeze

  def up # rubocop:disable Metrics/AbcSize
    Migration::MigrationSquasher.squash(migrations) do
      create_table :github_pull_requests do |t|
        t.references :github_user
        t.references :merged_by

        t.bigint :github_id # may be null if we receive a comment and just know the html_url
        t.integer :number, null: false
        t.string :github_html_url, null: false
        t.string :state, null: false
        t.string :repository, null: false
        t.datetime :github_updated_at, precision: nil
        t.string :title
        t.text :body
        t.boolean :draft
        t.boolean :merged
        t.datetime :merged_at, precision: nil
        t.integer :comments_count
        t.integer :review_comments_count
        t.integer :additions_count
        t.integer :deletions_count
        t.integer :changed_files_count
        t.json :labels # [{name, color}]
        t.timestamps precision: nil
        t.string :repository_html_url
        t.text :merge_commit_sha
      end

      create_join_table :github_pull_requests, :work_packages do |t|
        t.index :github_pull_request_id, name: "github_pr_wp_pr_id"
        t.index %i[github_pull_request_id work_package_id],
                unique: true,
                name: "unique_index_gh_prs_wps_on_gh_pr_id_and_wp_id"
      end

      # see: https://docs.github.com/en/rest/reference/users
      create_table :github_users do |t|
        t.bigint :github_id, null: false
        t.string :github_login, null: false
        t.string :github_html_url, null: false
        t.string :github_avatar_url, null: false

        t.timestamps precision: nil
      end

      # see: https://docs.github.com/en/rest/reference/checks
      create_table :github_check_runs do |t|
        t.references :github_pull_request, null: false

        t.bigint :github_id, null: false
        t.string :github_html_url, null: false
        t.bigint :app_id, null: false
        t.string :github_app_owner_avatar_url, null: false
        t.string :status, null: false
        t.string :name, null: false
        t.string :conclusion
        t.string :output_title
        t.string :output_summary
        t.string :details_url
        t.datetime :started_at, precision: nil
        t.datetime :completed_at, precision: nil

        t.timestamps precision: nil
      end

      create_table :deploy_targets do |t|
        t.text :type, null: false
        t.text :host, null: false, index: { unique: true }
        t.jsonb :options, null: false, default: {}

        t.timestamps
      end

      create_table :deploy_status_checks do |t|
        t.references :deploy_target
        t.references :github_pull_request

        t.text :core_sha, null: false

        t.timestamps
      end
    end
  end

  def down
    drop_table :github_pull_requests
    drop_table :github_pull_requests_work_packages
    drop_table :github_users
    drop_table :github_check_runs
    drop_table :deploy_targets
    drop_table :deploy_status_checks
  end

  private

  def migrations
    MIGRATION_FILES.map do |m|
      m.gsub(/_.*\z/, "")
    end
  end
end
